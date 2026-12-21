import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

const _kWhatsApp = '5544999779090';

class ScantruckSupportButtons extends StatelessWidget {
  const ScantruckSupportButtons({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: _openWhatsApp,
          icon: const Icon(Icons.chat, size: 16),
          label: const Text('Chamar no WhatsApp',
              style: TextStyle(fontSize: 12)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF128C4A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _showComputerSummary,
          icon: const Icon(Icons.computer, size: 16),
          label: const Text('Dados do computador',
              style: TextStyle(fontSize: 12)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          ),
        ),
      ],
    ).marginSymmetric(horizontal: 14);
  }

  // The password is never sent: only the ID goes in the message.
  Future<void> _openWhatsApp() async {
    final id = gFFI.serverModel.serverId.text;
    await launchUrl(Uri.https('wa.me', '/$_kWhatsApp',
        {'text': 'Olá! Preciso de suporte. Meu ID é $id'}));
  }

  Future<void> _showComputerSummary() async {
    final info = jsonDecode(await bind.mainGetComputerSummary())
        as Map<String, dynamic>;
    final disks = (info['disks'] as List<dynamic>? ?? []).join('\n');
    final text = [
      'Computador: ${info['hostname'] ?? ''}',
      'Sistema: ${info['os'] ?? ''}',
      'Processador: ${info['cpu'] ?? ''}',
      'Memória: ${info['memory'] ?? ''}',
      if (disks.isNotEmpty) 'Discos:\n$disks',
    ].join('\n');
    gFFI.dialogManager.show((setState, close, context) {
      return CustomAlertDialog(
        title: const Text('Dados do computador'),
        content: SelectableText(text),
        actions: [
          dialogButton('Copy', onPressed: () {
            Clipboard.setData(ClipboardData(text: text));
            showToast(translate('Copied'));
          }),
          dialogButton('Close', onPressed: close, isOutline: true),
        ],
        onCancel: close,
      );
    });
  }
}
