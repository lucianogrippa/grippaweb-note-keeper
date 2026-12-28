import 'package:flutter/material.dart';
import 'package:note_keeper/app/services/network_transfer_service.dart';
import 'package:note_keeper/l10n/l10n.dart';

/// Shows the address and the code to type on the other device. The content is
/// available only while this dialog is open.
class NetworkShareDialog extends StatelessWidget {
  const NetworkShareDialog({
    super.key,
    required this.share,
    required this.code,
    this.help,
  });

  final NetworkShare share;
  final String code;

  /// What to do on the other device, by default to receive notes
  final String? help;

  String _describe(AppLocalizations l10n, ShareStatus status) =>
      switch (status) {
        ShareStatus.waiting => l10n.networkWaiting,
        ShareStatus.delivered => l10n.networkDelivered,
        ShareStatus.expired => l10n.networkExpired,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final valueStyle = Theme.of(
      context,
    ).textTheme.titleLarge?.copyWith(fontFamily: 'monospace');
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.networkSend),
      content: SizedBox(
        width: 500,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(help ?? l10n.networkSendHelp),
            const SizedBox(height: 16),
            Text(l10n.networkAddress),
            for (final address in share.addresses)
              SelectableText(address, style: valueStyle),
            if (share.addresses.length > 1) Text(l10n.networkManyAddresses),
            const SizedBox(height: 16),
            Text(l10n.importCode),
            SelectableText(code, style: valueStyle),
            const SizedBox(height: 16),
            ValueListenableBuilder(
              valueListenable: share.status,
              builder: (context, status, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (status == ShareStatus.waiting)
                    const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(_describe(l10n, status)),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

typedef NetworkSource = ({String address, String code});

/// Asks for the values shown by the other device.
class NetworkReceiveDialog extends StatefulWidget {
  const NetworkReceiveDialog({super.key, this.initial});

  /// Values of the previous attempt
  final NetworkSource? initial;

  @override
  State<NetworkReceiveDialog> createState() => _NetworkReceiveDialogState();
}

class _NetworkReceiveDialogState extends State<NetworkReceiveDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _address = TextEditingController(text: widget.initial?.address);
  late final _code = TextEditingController(text: widget.initial?.code);

  @override
  void dispose() {
    _address.dispose();
    _code.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop<NetworkSource>(context, (
      address: _address.text.trim(),
      code: _code.text.trim(),
    ));
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? context.l10n.networkFieldRequired
      : null;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(context.l10n.networkReceive),
    content: SizedBox(
      width: 500,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.networkReceiveHelp),
            const SizedBox(height: 16),
            TextFormField(
              controller: _address,
              autofocus: true,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: context.l10n.networkAddress,
                hintText: '192.168.1.20',
              ),
              validator: _required,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _code,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(labelText: context.l10n.importCode),
              validator: _required,
              onFieldSubmitted: (_) => _confirm(),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      FilledButton(
        onPressed: _confirm,
        child: Text(context.l10n.importContinue),
      ),
    ],
  );
}
