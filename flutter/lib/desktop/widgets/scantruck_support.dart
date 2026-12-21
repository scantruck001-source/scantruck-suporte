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
          label: Text(translate('Chat on WhatsApp'),
              style: const TextStyle(fontSize: 12)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF128C4A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _showThisComputer,
          icon: const Icon(Icons.computer, size: 16),
          label: Text(translate('Computer info'),
              style: const TextStyle(fontSize: 12)),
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
        {'text': '${translate('Hello! I need support. My ID is')} $id'}));
  }

  Future<void> _showThisComputer() async {
    final info = jsonDecode(await bind.mainGetComputerSummary())
        as Map<String, dynamic>;
    showComputerSummary(
        gFFI.dialogManager, translate('This computer'), info);
  }
}

double _gb(dynamic bytes) => (bytes as num) / (1024 * 1024 * 1024);

String _uptime(dynamic seconds) {
  final d = Duration(seconds: (seconds as num).toInt());
  return d.inDays > 0
      ? '${d.inDays} d ${d.inHours % 24} h'
      : '${d.inHours} h ${d.inMinutes % 60} min';
}

void showComputerSummary(OverlayDialogManager dialogManager, String title,
    Map<String, dynamic> info) {
  final lines = <List<String>>[
    [translate('Computer name'), '${info['hostname'] ?? ''}'],
    if ('${info['model'] ?? ''}'.isNotEmpty) 
      [translate('Computer model'), '${info['model']}'],
    [translate('Operating system'), '${info['os'] ?? ''}'],
    [translate('Processor'), '${info['cpu'] ?? ''}'],
    if (info['uptime'] is num) 
      [translate('Running for'), _uptime(info['uptime'])],
  ];
  final usage = <Map<String, dynamic>>[
    if (info['memory_total'] is num && info['memory_free'] is num)
      {
        'name': translate('Memory'),
        'free': info['memory_free'],
        'total': info['memory_total']
      },
    for (final d in (info['disks'] as List<dynamic>? ?? []))
      {
        'name': '${translate('Disk')} ${d['name']}',
        'free': d['free'],
        'total': d['total']
      },
  ];
  String usageText(Map<String, dynamic> u) =>
      '${_gb(u['free']).toStringAsFixed(1)} ${translate('GB free of')} '
      '${_gb(u['total']).toStringAsFixed(1)} GB';
  final text = [
    for (final l in lines) '${l[0]}: ${l[1]}',
    for (final u in usage) '${u['name']}: ${usageText(u)}',
  ].join('\n');

  dialogManager.show((setState, close, context) {
    Widget bar(Map<String, dynamic> u) {
      final total = (u['total'] as num).toDouble();
      final used =
          total <= 0 ? 0.0 : (1 - (u['free'] as num) / total).clamp(0.0, 1.0);
      final low = used > 0.9;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: Text('${u['name']}',
                    style: const TextStyle(fontWeight: FontWeight.bold))),
            Text(low ? '${usageText(u)} (${translate('almost full')})' : usageText(u)),
          ]),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: used.toDouble(),
            minHeight: 8,
            color: low ? MyTheme.accent : const Color(0xFF128C4A),
            backgroundColor: Colors.grey.withOpacity(0.25),
          ),
        ],
      ).marginOnly(top: 12);
    }

    return CustomAlertDialog(
      title: Text(title),
      contentBoxConstraints: const BoxConstraints(minWidth: 460, maxWidth: 520),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines)
            SelectableText('${l[0]}: ${l[1]}').marginOnly(bottom: 6),
          for (final u in usage) bar(u),
        ],
      ),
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
