import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:note_keeper/app/domain/transfer.dart';
import 'package:note_keeper/app/services/network_transfer_service.dart';
import 'package:note_keeper/app/services/transfer_envelope.dart';
import 'package:note_keeper/features/transfer/network_dialogs.dart';
import 'package:note_keeper/features/transfer/transfer_dialogs.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Steps shared by the transfer of notes and by the copy of the account.

/// Lets the user choose a file and reads it. Returns null if cancelled.
Future<Uint8List?> chooseTransferFile(String extension) async {
  final file = await openFile(
    acceptedTypeGroups: [
      // Mobile systems do not know this extension and would hide the file
      if (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)
        XTypeGroup(label: 'Note Keeper', extensions: [extension]),
    ],
  );
  if (file == null) return null;
  if (await file.length() > TransferEnvelope.maxFileSize) {
    throw const InvalidTransferFileException();
  }
  return file.readAsBytes();
}

/// Text for an error of the sending device, or null if it is not a known one.
String? describeSendError(AppLocalizations l10n, Object error) =>
    switch (error) {
      NoLocalNetworkException() => l10n.networkUnavailable,
      SocketException() => l10n.networkUnavailable,
      // Android cannot give a path for every folder, such as cloud ones
      FileSystemException() ||
      PlatformException() => l10n.exportLocationUnavailable,
      _ => null,
    };

/// Text for an error of the receiving device, or null if it is not a known one.
String? describeReceiveError(AppLocalizations l10n, Object error) =>
    switch (error) {
      InvalidTransferFileException() => l10n.importFileInvalid,
      UnsupportedTransferVersionException() => l10n.importFileUnsupported,
      InvalidTransferCodeException() => l10n.importCodeInvalid,
      InvalidDeviceAddressException() => l10n.networkAddressInvalid,
      DeviceUnreachableException() => l10n.networkUnreachable,
      _ => null,
    };

Future<void> showExportCompleted(BuildContext context, TransferExport result) =>
    showDialog<void>(
      context: context,
      // The code is shown only once
      barrierDismissible: false,
      builder: (context) => ExportCompletedDialog(result: result),
    );

/// Shows [share] until the user closes the dialog, then ends it.
Future<void> showNetworkShare(
  BuildContext context,
  NetworkShare share, {
  required String code,
  String? help,
}) async {
  try {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          NetworkShareDialog(share: share, code: code, help: help),
    );
  } finally {
    await share.close();
  }
}
