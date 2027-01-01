import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/server.dart';

Future<List<Server>> fetchServers() async {
  final r = await http.get(Uri.parse('http://www.vpngate.net/api/iphone/'))
      .timeout(const Duration(seconds: 30));
  if (r.statusCode != 200) throw Exception('VPNGate HTTP ${r.statusCode}');
  final out = <Server>[];
  for (final line in const LineSplitter().convert(utf8.decode(r.bodyBytes, allowMalformed: true))) {
    if (line.startsWith('*') || line.startsWith('#')) continue;
    final f = line.split(',');
    if (f.length < 15) continue;
    try {
      // The last column is the config; free-text columns may contain commas.
      var conf = utf8.decode(base64.decode(f.last.trim()), allowMalformed: true);
      conf += '\ndata-ciphers AES-256-GCM:AES-128-GCM:AES-128-CBC\n';
      out.add(Server(name: f[0], ip: f[1], ping: int.tryParse(f[3]) ?? 9999,
          country: f[5], code: f[6], sessions: int.tryParse(f[7]) ?? 0, config: conf));
    } on FormatException { continue; }
  }
  return out;
}

class IpInfo {
  final String ip, isp, place, code;
  IpInfo(this.ip, this.isp, this.place, this.code);
}

Future<IpInfo> checkIp() async {
  const t = Duration(seconds: 10);
  final ip = (await http.get(Uri.parse('https://api.ipify.org')).timeout(t)).body.trim();
  final j = jsonDecode((await http.get(Uri.parse('http://ip-api.com/json/$ip')).timeout(t)).body);
  return IpInfo(ip, j['isp'] ?? '?', '${j['city']}, ${j['country']}', j['countryCode'] ?? '');
}

/// TCP handshake time from this device. Null for UDP or unreachable servers.
Future<int?> probe(Server s) async {
  final m = RegExp(r'^remote\s+(\S+)\s+(\d+)', multiLine: true).firstMatch(s.config);
  if (m == null || !RegExp(r'^proto\s+tcp', multiLine: true).hasMatch(s.config)) return null;
  final w = Stopwatch()..start();
  try {
    (await Socket.connect(m[1], int.parse(m[2]!), timeout: const Duration(seconds: 3))).destroy();
    return w.elapsedMilliseconds;
  } catch (_) { return null; }
}
