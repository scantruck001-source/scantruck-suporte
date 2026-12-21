import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/main.dart' show showCmWindow;
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

const _kTrustedOption = 'trusted-technicians';

/// Settings of the technician key of this computer, and of the technicians it accepts.
class TechnicianSettings extends StatefulWidget {
  final bool enabled;
  const TechnicianSettings({Key? key, required this.enabled}) : super(key: key);

  @override
  State<TechnicianSettings> createState() => _TechnicianSettingsState();
}

class _TechnicianSettingsState extends State<TechnicianSettings> {
  List<dynamic> _trusted() {
    final value = bind.mainGetOptionSync(key: _kTrustedOption);
    if (value.isEmpty) return [];
    try {
      return jsonDecode(value) as List<dynamic>;
    } catch (e) {
      debugPrint('Failed to parse the authorized technicians: $e');
      return [];
    }
  }

  void _confirm(String text, Future<void> Function() action) {
    gFFI.dialogManager.show((setState, close, context) {
      submit() async {
        close();
        await action();
        if (mounted) this.setState(() {});
      }

      return CustomAlertDialog(
        title: Text(translate('Technician access')),
        content: Text(translate(text)),
        actions: [
          dialogButton('Cancel', onPressed: close, isOutline: true),
          dialogButton('OK', onPressed: submit),
        ],
        onCancel: close,
      );
    });
  }

  Future<void> _generate() async {
    if (!await bind.mainTechnicianGenerateKey()) {
      showToast(translate('Failed'));
    }
  }

  Future<void> _revoke(dynamic technician) async {
    final rest = _trusted().where((t) => t['pk'] != technician['pk']).toList();
    await bind.mainSetOption(
        key: _kTrustedOption, value: rest.isEmpty ? '' : jsonEncode(rest));
  }

  @override
  Widget build(BuildContext context) {
    final fingerprint = bind.mainTechnicianFingerprint();
    final hasKey = fingerprint.isNotEmpty;
    final trusted = _trusted();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(translate('technician_key_tip')),
        const SizedBox(height: 8),
        if (hasKey)
          SelectableText('${translate('Your technician key')}: $fingerprint')
              .marginOnly(bottom: 8),
        Wrap(spacing: 10, runSpacing: 8, children: [
          ElevatedButton(
            onPressed: !widget.enabled
                ? null
                : () => hasKey
                    ? _confirm('technician_replace_tip', _generate)
                    : _generate().then((_) => setState(() {})),
            child: Text(translate(
                hasKey ? 'Generate a new key' : 'Generate technician key')),
          ),
          if (hasKey)
            OutlinedButton(
              onPressed: !widget.enabled
                  ? null
                  : () => _confirm('technician_remove_tip',
                      () => bind.mainTechnicianRemoveKey()),
              child: Text(translate('Delete key')),
            ),
        ]),
        const Divider(height: 28),
        Text(translate('Technicians allowed on this computer'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        if (trusted.isEmpty) Text(translate('None')).marginOnly(top: 6),
        for (final t in trusted)
          Row(children: [
            Expanded(child: Text('${t['name']}  (${t['fingerprint']})')),
            TextButton(
              onPressed: !widget.enabled
                  ? null
                  : () =>
                      _confirm('technician_revoke_tip', () => _revoke(t)),
              child: Text(translate('Remove access')),
            ),
          ]),
      ],
    ).marginOnly(left: 15, right: 15);
  }
}

// A click sent by the controller must not count as the answer of the person at this computer.
Future<bool> _isLocalClick(int connId) async {
  final clickedAt = DateTime.now().millisecondsSinceEpoch;
  await bind.cmCheckClickTime(connId: connId);
  await Future.delayed(const Duration(milliseconds: 120));
  return clickedAt - await bind.cmGetClickTime() > 120;
}

void showTechnicianRequest(int connId, String name) {
  // The window is often minimized, and the question would go unseen.
  showCmWindow().then((_) async {
    await windowManager.restore();
    await windowOnTop(null);
  });
  gFFI.dialogManager.show((setState, close, context) {
    answer(bool accept) async {
      if (accept && !await _isLocalClick(connId)) {
        showToast(translate('technician_local_click_tip'));
        return;
      }
      close();
      await bind.cmHandleTechnicianRequest(id: connId, accept: accept);
    }

    return CustomAlertDialog(
      title: Text(translate('Allow permanent access?')),
      contentBoxConstraints: const BoxConstraints(maxWidth: 360),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(translate('technician_request_tip')),
        ],
      ),
      // Keys can be sent by the controller too, so only the mouse answers.
      actions: [
        ExcludeFocus(
            child: dialogButton('Deny',
                onPressed: () => answer(false), isOutline: true)),
        ExcludeFocus(
            child: dialogButton('Allow', onPressed: () => answer(true))),
      ],
    );
  });
}
