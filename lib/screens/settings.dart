import 'dart:convert';
import 'dart:io';
import 'package:android_intent_plus/android_intent.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:installed_apps/installed_apps.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/app.dart';

const String kVerifiedRepoUrl = 'https://github.com/kumarsumit68439-code/aurora-vpn';
const String kGithubAccountUrl = 'https://github.com';
const String kGithubUsername = '@kumarsumit68439-code';
const String kSupportWhatsApp = '+91 7742936593';
const String kFirebaseDbUrl = 'https://apna-firebase-project-idfirebaseio.com';
const String kVoucherWebUrl = 'https://apna-firebase-project-id.web.app';

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  final _codeCtrl = TextEditingController();
  int _daysLeft = 30;
  bool _isPro = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

  Future<void> _loadPlan() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!prefs.containsKey('install_ts')) {
      await prefs.setInt('install_ts', now);
    }
    final proUntil = prefs.getInt('pro_until') ?? 0;
    if (proUntil > now) {
      setState(() {
        _isPro = true;
        _daysLeft = ((proUntil - now) / 86400000).ceil();
      });
    } else {
      final installTs = prefs.getInt('install_ts') ?? now;
      final trialEnd = installTs + (30 * 86400000);
      setState(() {
        _isPro = false;
        _daysLeft = trialEnd > now ? ((trialEnd - now) / 86400000).ceil() : 0;
      });
    }
  }

  Future<void> _openUrl(String rawUrl) async {
    final uri = Uri.parse(rawUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _copy('Link', rawUrl);
    }
  }

  Future<void> _redeem() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      _msg('Please enter a voucher code from the website.');
      return;
    }
    setState(() => _loading = true);
    try {
      final url = Uri.parse('$kFirebaseDbUrl/vouchers/$code.json');
      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200 && res.body != 'null') {
        final data = jsonDecode(res.body);
        if (data['used'] == true) {
          _msg('⚠️ This voucher has already been claimed!');
        } else {
          await http.patch(url, body: jsonEncode({'used': true, 'redeemedAt': DateTime.now().toIso8601String()}));
          final prefs = await SharedPreferences.getInstance();
          final now = DateTime.now().millisecondsSinceEpoch;
          final cur = prefs.getInt('pro_until') ?? now;
          final base = cur > now ? cur : now;
          await prefs.setInt('pro_until', base + (30 * 86400000));
          _codeCtrl.clear();
          await _loadPlan();
          _msg('🎉 Premium Pro Plan Unlocked for 30 Days!');
        }
      } else {
        _msg('❌ Invalid voucher code. Claim a fresh one from the website.');
      }
    } catch (_) {
      _msg('⚠️ Network error verifying voucher.');
    }
    setState(() => _loading = false);
  }

  void _msg(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    _msg('$label copied: $value');
  }

  Future<void> upload(App a) async {
    final r = await FilePicker.platform.pickFiles(withData: true);
    final f = r?.files.single;
    if (f?.bytes == null) return;
    if (f!.name.endsWith('.conf') || f.name.endsWith('.ovpn')) {
      a.import(f.name, String.fromCharCodes(f.bytes!));
      _msg('Imported ${f.name}! Check Servers tab.');
    }
  }

  Future<void> split(App a) async {
    final apps = await InstalledApps.getInstalledApps(excludeSystemApps: true, withIcon: false);
    if (!mounted) return;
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
      // 1. Premium Plan & Firebase Voucher Portal Card
      Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: _isPro ? Colors.amber : const Color(0xFF6D4AFF), width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_isPro ? Icons.workspace_premium : Icons.bolt,
                      color: _isPro ? Colors.amber : const Color(0xFF00F5D4)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isPro ? 'PREMIUM PRO UNLOCKED ( Days Left)' : 'FREE TRIAL ACTIVE ( Days Left)',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text('Claim your free/₹1 Pro voucher from our official portal:',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 6),
              InkWell(
                onTap: () => _openUrl(kVoucherWebUrl),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6D4AFF).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.language, size: 18, color: Color(0xFF00F5D4)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          kVoucherWebUrl,
                          style: const TextStyle(
                            color: Color(0xFF00F5D4),
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const Icon(Icons.open_in_new, size: 16, color: Color(0xFF00F5D4)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _codeCtrl,
                decoration: const InputDecoration(
                  hintText: 'Paste Voucher Code (AURORA-PRO-XXXXXX)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _loading ? null : _redeem,
                      icon: const Icon(Icons.lock_open, size: 18),
                      label: Text(_loading ? 'Unlocking...' : 'Unlock Pro Plan'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _openUrl(kVoucherWebUrl),
                    icon: const Icon(Icons.redeem, size: 18),
                    label: const Text('Claim Voucher'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),

      // 2. Theme & Protocol Controls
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
          onTap: () => split(a)),
      ListTile(
          title: const Text('Import .conf or .ovpn'),
          subtitle: const Text('Load custom WireGuard or OpenVPN config file'),
          leading: const Icon(Icons.upload_file),
          onTap: () => upload(a)),
      const Divider(height: 32),

      // 3. Contact Support & GitHub Info Card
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
                  Text('Contact Support & Developer Info', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.chat, color: Colors.green),
                title: const Text('WhatsApp Support'),
                subtitle: const Text(kSupportWhatsApp),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => _openUrl('https://wa.me'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.person, color: Color(0xFF6D4AFF)),
                title: const Text('GitHub Account'),
                subtitle: const Text('kumarsumit68439-code (https://github.com)'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => _openUrl(kGithubAccountUrl),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.code, color: Color(0xFF00F5D4)),
                title: const Text('Verified Source Repository'),
                subtitle: const Text(kVerifiedRepoUrl),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => _openUrl(kVerifiedRepoUrl),
              ),
            ],
          ),
        ),
      ),
    ]);
  }
}
