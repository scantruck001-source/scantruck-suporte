import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

const _kWhatsApp = '5544999779090';

// Raise it on every published build: the RustDesk version below it doesn't change.
const kScantruckVersion = '2.0';

class ScantruckSiteLink extends StatelessWidget {
  const ScantruckSiteLink({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      widthFactor: 1,
      child: InkWell(
        onTap: () => launchUrl(Uri.parse('https://scantruck.com.br'),
            mode: LaunchMode.externalApplication),
        child: const Text('www.scantruck.com.br',
                style: TextStyle(
                    fontSize: 12, decoration: TextDecoration.underline))
            .marginSymmetric(horizontal: 8, vertical: 4),
      ),
    );
  }
}

class ScantruckSupportButtons extends StatelessWidget {
  const ScantruckSupportButtons({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WhatsAppSupportButton(),
        const SizedBox(height: 8),
        if (isWindows) ...[
          OutlinedButton.icon(
            onPressed: showFixedPasswordDialog,
            icon: const Icon(Icons.password, size: 16),
            label: Text(translate('Set fixed password'),
                style: const TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            ),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          onPressed: _showThisComputer,
          icon: const Icon(Icons.computer, size: 16),
          label: Text(translate('Computer info'),
              style: const TextStyle(fontSize: 12)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          ),
        ),
        const Text('Scantruck Suporte $kScantruckVersion',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11))
            .marginOnly(top: 8),
      ],
    ).marginSymmetric(horizontal: 14);
  }

  Future<void> _showThisComputer() async {
    final info = jsonDecode(await bind.mainGetComputerSummary())
        as Map<String, dynamic>;
    showComputerSummary(
        gFFI.dialogManager, translate('This computer'), info);
  }
}

class WhatsAppSupportButton extends StatelessWidget {
  final double fontSize;
  const WhatsAppSupportButton({Key? key, this.fontSize = 12}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => showWhatsAppSupport(gFFI.dialogManager),
      icon: Icon(Icons.chat, size: fontSize + 4),
      label: Text(translate('Chat on WhatsApp'),
          style: TextStyle(fontSize: fontSize)),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF128C4A),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      ),
    );
  }
}

const _kSubjects = ['Installation', 'Program error', 'Buy'];

void showWhatsAppSupport(OverlayDialogManager dialogManager) {
  var subject = _kSubjects.first;
  var includeInfo = false;

  dialogManager.show((setState, close, context) {
    // The password is never part of the message.
    Future<void> submit() async {
      final lines = [
        translate('Hello! I am contacting you from Scantruck Suporte.'),
        '${translate('Subject')}: ${translate(subject)}',
        '${translate('My ID is')} ${await bind.mainGetMyId()}',
      ];
      if (includeInfo) {
        final info = jsonDecode(await bind.mainGetComputerSummary())
            as Map<String, dynamic>;
        lines.addAll(['', _summaryText(info)]);
      }
      close();
      await launchUrl(
          Uri.parse(
              'https://wa.me/$_kWhatsApp?text=${Uri.encodeComponent(lines.join('\n'))}'),
          mode: LaunchMode.externalApplication);
    }

    return CustomAlertDialog(
      title: Text(translate('How can we help?')),
      contentBoxConstraints: const BoxConstraints(maxWidth: 360),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in _kSubjects)
            RadioListTile<String>(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(translate(s)),
              value: s,
              groupValue: subject,
              onChanged: (v) => setState(() => subject = v ?? subject),
            ),
          const Divider(),
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(translate('Send device info too')),
            subtitle: Text(translate('Name, system, processor, memory and disk')),
            value: includeInfo,
            onChanged: (v) => setState(() => includeInfo = v ?? false),
          ),
          Text(translate('Your password is not sent.'),
                  style: const TextStyle(fontSize: 12))
              .marginOnly(top: 6),
        ],
      ),
      actions: [
        dialogButton('Cancel', onPressed: close, isOutline: true),
        dialogButton('Open WhatsApp', onPressed: submit),
      ],
      onSubmit: submit,
      onCancel: close,
    );
  });
}

double _gb(dynamic bytes) => (bytes as num) / (1024 * 1024 * 1024);

String _uptime(dynamic seconds) {
  final d = Duration(seconds: (seconds as num).toInt());
  return d.inDays > 0
      ? '${d.inDays} d ${d.inHours % 24} h'
      : '${d.inHours} h ${d.inMinutes % 60} min';
}

List<List<String>> _summaryLines(Map<String, dynamic> info) => [
    [translate('Computer name'), '${info['hostname'] ?? ''}'],
    if ('${info['model'] ?? ''}'.isNotEmpty)
      [translate('Computer model'), '${info['model']}'],
    [translate('Operating system'), '${info['os'] ?? ''}'],
    [translate('Processor'), '${info['cpu'] ?? ''}'],
    if (info['uptime'] is num)
      [translate('Running for'), _uptime(info['uptime'])],
      if (info['memory_total'] is! num && info['memory'] != null)
        [translate('Memory'), '${info['memory']}'],
    ];

List<Map<String, dynamic>> _summaryUsage(Map<String, dynamic> info) => [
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

String _usageText(Map<String, dynamic> u) =>
      '${_gb(u['free']).toStringAsFixed(1)} ${translate('GB free of')} '
      '${_gb(u['total']).toStringAsFixed(1)} GB';

String _summaryText(Map<String, dynamic> info) => [
      for (final l in _summaryLines(info)) '${l[0]}: ${l[1]}',
      for (final u in _summaryUsage(info)) '${u['name']}: ${_usageText(u)}',
    ].join('\n');

void showComputerSummary(OverlayDialogManager dialogManager, String title,
    Map<String, dynamic> info) {
  final lines = _summaryLines(info);
  final usage = _summaryUsage(info);
  final text = _summaryText(info);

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
            Text(low ? '${_usageText(u)} (${translate('almost full')})' : _usageText(u)),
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

// No Windows prompt here, unlike the security settings: instead, nobody may be connected,
// or whoever got in once with a one-time password could leave a way back in.
Future<bool> _nobodyConnected() async {
  if (await bind.mainControlledSessionCount() > 0) {
    showToast(translate('fixed_password_remote_tip'));
    return false;
  }
  return true;
}

Future<void> showFixedPasswordDialog() async {
  if (!await _nobodyConnected()) return;
  final p0 = TextEditingController();
  final p1 = TextEditingController();
  var err = '';
  gFFI.dialogManager.show((setState, close, context) {
    submit() async {
      final pass = p0.text.trim();
      if (pass.length < 8) {
        setState(() => err = translate('fixed_password_tip'));
        return;
      }
      if (p1.text.trim() != pass) {
        setState(() => err = translate('The confirmation is not identical.'));
        return;
      }
      if (!await _nobodyConnected()) {
        close();
        return;
      }
      if (!await bind.mainSetPermanentPasswordWithResult(password: pass)) {
        setState(() => err = translate('Failed'));
        return;
      }
      close();
      showToast(translate('Fixed password saved'));
    }

    return CustomAlertDialog(
      title: Text(translate('Set fixed password')),
      contentBoxConstraints: const BoxConstraints(maxWidth: 360),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(translate('fixed_password_tip')),
          const SizedBox(height: 12),
          TextField(
            controller: p0,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(labelText: translate('Password')),
          ),
          TextField(
            controller: p1,
            obscureText: true,
            decoration: InputDecoration(labelText: translate('Confirmation')),
            onSubmitted: (_) => submit(),
          ),
          if (err.isNotEmpty)
            Text(err, style: const TextStyle(color: Colors.red))
                .marginOnly(top: 8),
        ],
      ),
      actions: [
        dialogButton('Cancel', onPressed: close, isOutline: true),
        dialogButton('OK', onPressed: submit),
      ],
      onSubmit: submit,
      onCancel: close,
    );
  });
}
