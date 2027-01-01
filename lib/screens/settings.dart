import 'dart:io';
import 'package:android_intent_plus/android_intent.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:provider/provider.dart';
import '../providers/app.dart';

const String kVerifiedRepoUrl = 'https://github.com/kumarsumit68439-code/aurora-vpn';

class Settings extends StatelessWidget {
  const Settings({super.key});

  Future<void> upload(BuildContext context, App a) async {
    final r = await FilePicker.platform.pickFiles(withData: true);
    final f = r?.files.single;
    if (f?.bytes == null) return;
    if (f!.name.endsWith('.conf') || f.name.endsWith('.ovpn')) {
      a.import(f.name, String.fromCharCodes(f.bytes!));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported ${f.name}! Check Servers tab.')),
        );
      }
    }
  }

  Future<void> split(BuildContext context, App a) async {
    final apps = await InstalledApps.getInstalledApps(excludeSystemApps: true, withIcon: false);
    if (!context.mounted) return;
    final chosen = {...a.excluded};
    await showModalBottomSheet(context: context, builder: (_) => StatefulBuilder(
      builder: (_, set) => ListView(children: [
        const ListTile(title: Text('Apps that bypass the VPN')),
        for (final p in apps)
          CheckboxListTile(title: Text(p.name), value: chosen.contains(p.packageName),
              onChanged: (v) => set(() => v! ? chosen.add(p.packageName) : chosen.remove(p.packageName))),
      ])));
    a.save('excluded', chosen.toList());
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<App>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Theme', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      SegmentedButton<int>(segments: const [
        ButtonSegment(value: 0, label: Text('Light')),
        ButtonSegment(value: 1, label: Text('Dark')),
        ButtonSegment(value: 2, label: Text('Dark Grey')),
      ], selected: {a.theme}, onSelectionChanged: (v) => a.save('theme', v.first)),
      const SizedBox(height: 16),
      const Text('Quick Connect protocol', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      SegmentedButton<bool>(segments: const [
        ButtonSegment(value: false, label: Text('OpenVPN')),
        ButtonSegment(value: true, label: Text('WireGuard')),
      ], selected: {a.preferWg}, onSelectionChanged: (v) => a.save('wg', v.first)),
      const SizedBox(height: 12),
      SwitchListTile(title: const Text('Kill switch'),
        subtitle: Text(Platform.isAndroid
            ? 'Turn on "Always-on VPN" and "Block connections without VPN" in system settings.'
            : 'Not available in this build on this platform.'),
        value: false,
        onChanged: Platform.isAndroid
            ? (_) => const AndroidIntent(action: 'android.settings.VPN_SETTINGS').launch() : null),
      if (Platform.isAndroid) ListTile(
          leading: const Icon(Icons.call_split),
          title: const Text('Split tunneling'),
          subtitle: Text('${a.excluded.length} apps excluded. Applies on next connect.'),
          onTap: () => split(context, a)),
      ListTile(
          title: const Text('Import .conf or .ovpn'),
          subtitle: const Text('Load custom WireGuard or OpenVPN config file'),
          leading: const Icon(Icons.upload_file),
          onTap: () => upload(context, a)),
      const Divider(height: 32),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.verified, color: Colors.greenAccent, size: 20),
                  SizedBox(width: 8),
                  Text('Aurora VPN • Verified Build', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              const Text('App ID: com.example.auroravpn', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 4),
              InkWell(
                onTap: () {
                  Clipboard.setData(const ClipboardData(text: kVerifiedRepoUrl));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('GitHub Repository link copied!')),
                  );
                },
                child: Row(
                  children: [
                    const Icon(Icons.link, size: 16, color: Color(0xFF6D4AFF)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(kVerifiedRepoUrl,
                        style: const TextStyle(color: Color(0xFF6D4AFF), decoration: TextDecoration.underline, fontSize: 13)),
                    ),
                    const Icon(Icons.copy, size: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ]);
  }
}
