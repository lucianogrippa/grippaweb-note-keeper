import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';

/// The device is not connected to a local network.
class NoLocalNetworkException implements Exception {
  const NoLocalNetworkException();
}

/// The text is not the address of a device in the local network.
class InvalidDeviceAddressException implements Exception {
  const InvalidDeviceAddressException();
}

/// The other device does not answer, or the transfer was interrupted.
class DeviceUnreachableException implements Exception {
  const DeviceUnreachableException();
}

enum ShareStatus { waiting, delivered, expired }

/// Content offered to the other devices of the local network until [close].
abstract class NetworkShare {
  /// Addresses to type on the other device, the most likely one first
  List<String> get addresses;

  ValueListenable<ShareStatus> get status;

  Future<void> close();
}

/// Moves an already encrypted transfer between two devices of the same local
/// network. The connection itself is not encrypted: never share plain text.
abstract class INetworkTransferService {
  /// Offers [encryptedContent] for a limited time.
  Future<NetworkShare> share(String encryptedContent);

  /// Downloads the content offered by the device at [address].
  Future<Uint8List> receive(String address);
}

class NetworkTransferService implements INetworkTransferService {
  NetworkTransferService({
    this.port = defaultPort,
    this.shareDuration = const Duration(minutes: 10),
    this.timeout = const Duration(seconds: 10),
    Future<List<String>> Function()? findLocalAddresses,
  }) : _findLocalAddresses = findLocalAddresses ?? _localAddresses;

  static const defaultPort = 47821;
  static const _path = '/transfer';

  final int port;
  final Duration shareDuration;
  final Duration timeout;
  final Future<List<String>> Function() _findLocalAddresses;

  @override
  Future<NetworkShare> share(String encryptedContent) async {
    final addresses = await _findLocalAddresses();
    if (addresses.isEmpty) throw const NoLocalNetworkException();
    final server = await _bind();
    return _HttpShare(
      server,
      utf8.encode(encryptedContent),
      addresses: [
        for (final address in addresses)
          server.port == defaultPort ? address : '$address:${server.port}',
      ],
      duration: shareDuration,
    );
  }

  /// The fixed port allows a firewall rule, but it can be already in use.
  Future<HttpServer> _bind() async {
    try {
      return await HttpServer.bind(InternetAddress.anyIPv4, port);
    } on SocketException {
      return HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
  }

  @override
  Future<Uint8List> receive(String address) async {
    final uri = _parseAddress(address);
    final client = HttpClient()
      ..connectionTimeout = timeout
      // Local addresses must not go through a proxy
      ..findProxy = (_) => 'DIRECT';
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      request.followRedirects = false;
      final response = await request.close().timeout(timeout);
      if (response.statusCode != HttpStatus.ok) {
        throw const DeviceUnreachableException();
      }
      final content = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(timeout)) {
        content.add(chunk);
        if (content.length > TransferEnvelope.maxFileSize) {
          throw const InvalidTransferFileException();
        }
      }
      return content.takeBytes();
    } on IOException {
      throw const DeviceUnreachableException();
    } on TimeoutException {
      throw const DeviceUnreachableException();
    } finally {
      client.close(force: true);
    }
  }

  static Uri _parseAddress(String text) {
    final match = RegExp(
      r'^(\d{1,3}(?:\.\d{1,3}){3})(?::(\d{1,5}))?$',
    ).firstMatch(text.trim());
    final address = InternetAddress.tryParse(match?.group(1) ?? '');
    final port = int.parse(match?.group(2) ?? '$defaultPort');
    if (address == null || !_isLocal(address) || port < 1 || port > 65535) {
      throw const InvalidDeviceAddressException();
    }
    return Uri(
      scheme: 'http',
      host: address.address,
      port: port,
      path: _path,
    );
  }

  /// Private, link-local and loopback IPv4 addresses.
  static bool _isLocal(InternetAddress address) {
    if (address.type != InternetAddressType.IPv4) return false;
    final [first, second, ...] = address.rawAddress;
    return address.isLoopback ||
        first == 10 ||
        (first == 172 && second >= 16 && second <= 31) ||
        (first == 192 && second == 168) ||
        (first == 169 && second == 254);
  }

  /// Skips the networks of virtual machines and containers, and puts wireless
  /// and wired interfaces first.
  static Future<List<String>> _localAddresses() async {
    final virtual = RegExp('^(docker|br-|veth|virbr|vmnet|vEthernet)');
    final physical = RegExp('^(wl|en|eth|wi-?fi)', caseSensitive: false);
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    final candidates = interfaces
        .where((interface) => !virtual.hasMatch(interface.name))
        .toList();
    return [
      for (final likely in [true, false])
        for (final interface in candidates)
          if (physical.hasMatch(interface.name) == likely)
            for (final address in interface.addresses)
              if (_isLocal(address)) address.address,
    ];
  }
}

class _HttpShare implements NetworkShare {
  _HttpShare(
    this._server,
    this._content, {
    required this.addresses,
    required Duration duration,
  }) {
    _server.listen(_answer);
    _timer = Timer(duration, () {
      if (_status.value == ShareStatus.waiting) {
        _status.value = ShareStatus.expired;
      }
      close();
    });
  }

  final HttpServer _server;
  final List<int> _content;
  final _status = ValueNotifier(ShareStatus.waiting);
  late final Timer _timer;

  @override
  final List<String> addresses;

  @override
  ValueListenable<ShareStatus> get status => _status;

  Future<void> _answer(HttpRequest request) async {
    final response = request.response;
    try {
      final remote = request.connectionInfo?.remoteAddress;
      final accepted =
          remote != null &&
          NetworkTransferService._isLocal(remote) &&
          request.method == 'GET' &&
          request.uri.path == NetworkTransferService._path;
      if (!accepted) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }
      response.headers.contentType = ContentType.binary;
      response.contentLength = _content.length;
      response.add(_content);
      await response.close();
      _status.value = ShareStatus.delivered;
    } on IOException catch (error) {
      // The other device can try again
      debugPrint('Transfer interrupted: $error');
    }
  }

  @override
  Future<void> close() async {
    _timer.cancel();
    await _server.close(force: true);
  }
}
