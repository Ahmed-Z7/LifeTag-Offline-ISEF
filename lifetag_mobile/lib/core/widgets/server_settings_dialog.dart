import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';

/// Lets the presenter point the app at the laptop running Life Tag
/// (offline ISEF demo) or back at the online server.
Future<void> showServerSettingsDialog(BuildContext context, WidgetRef ref) async {
  final controller = TextEditingController(text: ref.read(serverUrlProvider));
  String? status;
  bool testing = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) {
        Future<void> test() async {
          setState(() {
            testing = true;
            status = null;
          });
          final url = normalizeServerUrl(controller.text);
          try {
            final res = await Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 4),
              receiveTimeout: const Duration(seconds: 4),
            )).get('$url/api/health');
            status = res.statusCode == 200
                ? 'Connected (${res.data is Map ? res.data['mode'] : 'ok'})'
                : 'Server answered ${res.statusCode}';
          } catch (_) {
            status = 'Cannot reach $url. Is this phone on the Life Tag Wi-Fi?';
          }
          setState(() => testing = false);
        }

        return AlertDialog(
          title: const Text('Life Tag server'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Offline demo: the address printed by the laptop, e.g. http://192.168.8.10:5094',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                ActionChip(
                  label: const Text('Offline default'),
                  onPressed: () => controller.text = kOfflineServerUrl,
                ),
                ActionChip(
                  label: const Text('Online'),
                  onPressed: () => controller.text = kOnlineServerUrl,
                ),
              ]),
              if (testing) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
              if (status != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(status!, style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: testing ? null : test, child: const Text('Test')),
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                await setServerUrl(ref, controller.text);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ),
  );
}
