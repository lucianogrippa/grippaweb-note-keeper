import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:note_keeper/app/services/network_transfer_service.dart';

void main() {
  NetworkTransferService create({
    int port = 0,
    Duration duration = const Duration(minutes: 1),
    List<String> addresses = const ['127.0.0.1'],
  }) => NetworkTransferService(
    port: port,
    shareDuration: duration,
    timeout: const Duration(seconds: 2),
    findLocalAddresses: () async => addresses,
  );

  test('the content is received until the share is closed', () async {
    final service = create();
    final content = 'encrypted è ' * 50000;
    final share = await service.share(content);
    addTearDown(share.close);
    final address = share.addresses.single;
    expect(share.status.value, ShareStatus.waiting);

    expect(utf8.decode(await service.receive(' $address ')), content);
    expect(utf8.decode(await service.receive(address)), content);
    expect(share.status.value, ShareStatus.delivered);

    await share.close();
    await expectLater(
      service.receive(address),
      throwsA(isA<DeviceUnreachableException>()),
    );
  });

  test('other requests are refused', () async {
    final share = await create().share('encrypted');
    addTearDown(share.close);
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final base = 'http://${share.addresses.single}';
    for (final (method, path) in [('GET', '/'), ('POST', '/transfer')]) {
      final request = await client.openUrl(method, Uri.parse('$base$path'));
      final response = await request.close();
      expect(response.statusCode, HttpStatus.notFound);
      await response.drain<void>();
    }
    expect(share.status.value, ShareStatus.waiting);
  });

  test('the share expires', () async {
    final service = create(duration: const Duration(milliseconds: 50));
    final share = await service.share('encrypted');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(share.status.value, ShareStatus.expired);
    await expectLater(
      service.receive(share.addresses.single),
      throwsA(isA<DeviceUnreachableException>()),
    );
  });

  test('another port is used when the default one is busy', () async {
    final busy = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    addTearDown(busy.close);
    final service = create(port: busy.port);
    final share = await service.share('encrypted');
    addTearDown(share.close);
    expect(share.addresses.single, isNot(endsWith(':${busy.port}')));
    expect(utf8.decode(await service.receive(share.addresses.single)), 'encrypted');
  });

  test('a local network is required', () async {
    await expectLater(
      create(addresses: []).share('encrypted'),
      throwsA(isA<NoLocalNetworkException>()),
    );
  });

  test('only addresses of the local network are accepted', () async {
    for (final address in [
      '',
      'example.com',
      '8.8.8.8',
      '172.32.0.1',
      '192.168.1',
      '192.168.1.999',
      '192.168.1.20:0',
      '192.168.1.20:70000',
      '192.168.1.20/path',
      'http://192.168.1.20',
    ]) {
      await expectLater(
        create().receive(address),
        throwsA(isA<InvalidDeviceAddressException>()),
        reason: address,
      );
    }
  });
}
