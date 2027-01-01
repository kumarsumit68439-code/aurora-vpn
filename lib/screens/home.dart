import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/server.dart';
import '../providers/app.dart';
import '../services/tunnel.dart';
import '../widgets/visuals.dart';

class Home extends StatelessWidget {
  const Home({super.key});
  String rate(List<double> v) => v.isEmpty ? '—' : '${(v.last / 1024).toStringAsFixed(1)} KB/s';
  @override
  Widget build(BuildContext context) {
    final a = context.watch<App>();
    final on = a.stage == Stage.on;
    final d = a.since == null ? Duration.zero : DateTime.now().difference(a.since!);
    final status = a.stage == Stage.connecting ? 'Connecting'
        : a.protected ? 'Protected' : on ? 'Connected, IP not verified' : 'Unprotected';
    final color = a.protected ? const Color(0xFF2CFFCC)
        : a.stage == Stage.off ? const Color(0xFFE5606B) : const Color(0xFF8A6EFF);
    final flag = Server(name: '', ip: '', country: '', config: '', code: a.ip?.code ?? '').flag;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('$flag $status', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: color)),
      Text(a.ip == null ? 'IP unknown' : '${a.ip!.ip}\n${a.ip!.isp}\n${a.ip!.place}',
          textAlign: TextAlign.center),
      Center(child: Radar(color)),
      if (a.error != null) Text(a.error!, textAlign: TextAlign.center),
      const SizedBox(height: 12),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(60)),
        onPressed: a.stage == Stage.off ? a.quickConnect : a.disconnect,
        child: AnimatedSwitcher(duration: const Duration(milliseconds: 250),
          child: Text(key: ValueKey(a.stage), a.stage == Stage.off ? 'Quick Connect'
              : a.stage == Stage.on ? 'Disconnect' : 'Cancel')),
      ),
      const SizedBox(height: 16),
      Text(d.toString().split('.').first, textAlign: TextAlign.center),
      Text('Down ${rate(a.down)}   Up ${rate(a.up)}', textAlign: TextAlign.center),
      SizedBox(height: 90, child: CustomPaint(painter: Graph(a.down, a.up))),
    ]);
  }
}
