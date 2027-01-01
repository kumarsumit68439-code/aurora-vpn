import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/server.dart';
import '../providers/app.dart';

class Servers extends StatefulWidget {
  final VoidCallback onPick;
  const Servers(this.onPick, {super.key});
  @override
  State<Servers> createState() => _ServersState();
}
class _ServersState extends State<Servers> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final a = context.watch<App>();
    final groups = <String, List<Server>>{};
    for (final s in [...a.imported, ...a.servers]) {
      if ('${s.country} ${s.ip} ${s.name}'.toLowerCase().contains(q)) {
        (groups[s.country] ??= []).add(s);
      }
    }
    final busiest = a.servers.fold(1, (m, s) => max(m, s.sessions));
    final names = groups.keys.toList()..sort();
    void pick(Future<void> f) { widget.onPick(); }
    return Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(
          decoration: const InputDecoration(hintText: 'Search country or IP', prefixIcon: Icon(Icons.search)),
          onChanged: (v) => setState(() => q = v.toLowerCase()))),
      ListTile(leading: const Icon(Icons.bolt), title: const Text('Fastest server'),
          onTap: () => pick(a.quickConnect())),
      if (a.loading) const LinearProgressIndicator(),
      Expanded(child: RefreshIndicator(onRefresh: a.loadServers, child: ListView(children: [
        for (final c in names)
          ExpansionTile(title: Text('${groups[c]!.first.flag} $c (${groups[c]!.length})'), children: [
            for (final s in groups[c]!..sort((x, y) => x.ping.compareTo(y.ping)))
              ListTile(
                title: Text('${s.ip}  ${s.wireGuard ? "WireGuard" : "OpenVPN"}'),
                subtitle: LinearProgressIndicator(value: s.sessions / busiest),
                trailing: Text(s.ping > 0 && s.ping < 9999 ? '${s.ping} ms' : '—'),
                onTap: () => pick(a.connect(s)),
              ),
          ]),
      ]))),
    ]);
  }
}
