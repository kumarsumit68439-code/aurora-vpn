import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/server.dart';
import '../services/api.dart';
import '../services/tunnel.dart';

class App extends ChangeNotifier {
  final SharedPreferences prefs;
  final tunnel = Tunnel();
  List<Server> servers = [], imported = [];
  List<String> excluded;
  Server? current;
  IpInfo? ip, baseline;
  Stage stage = Stage.off;
  String? error;
  bool loading = false;
  DateTime? since;
  int _rx = 0, _tx = 0;
  List<double> down = [], up = [];
  Timer? _clock, _timeout;
  DateTime _last = DateTime.now();

  App(this.prefs) : excluded = prefs.getStringList('excluded') ?? [] {
    tunnel.onStage = _stage;
    tunnel.onBytes = (rx, tx) {
      final now = DateTime.now(), dt = now.difference(_last).inMilliseconds / 1000;
      if (dt < 0.9) return;
      down = [...down, rx >= _rx ? (rx - _rx) / dt : 0].cast<double>();
      up = [...up, tx >= _tx ? (tx - _tx) / dt : 0].cast<double>();
      if (down.length > 40) { down.removeAt(0); up.removeAt(0); }
      _rx = rx; _tx = tx; _last = now;
      notifyListeners();
    };
    refreshIp();
    loadServers();
  }

  int get theme => prefs.getInt('theme') ?? 1;
  bool get preferWg => prefs.getBool('wg') ?? false;
  bool get protected => stage == Stage.on && ip != null && baseline != null && ip!.ip != baseline!.ip;
  void save(String k, Object v) {
    if (v is int) prefs.setInt(k, v);
    if (v is bool) prefs.setBool(k, v);
    if (v is List<String>) { prefs.setStringList(k, v); excluded = v; }
    notifyListeners();
  }

  Future<void> refreshIp() async {
    try {
      ip = await checkIp();
      if (stage == Stage.off) baseline = ip;
    } catch (e) { ip = null; error = 'IP check failed: $e'; }
    notifyListeners();
  }

  Future<void> loadServers() async {
    loading = true; notifyListeners();
    try { servers = await fetchServers(); error = null; }
    catch (e) { error = 'Server list failed: $e'; }
    loading = false; notifyListeners();
  }

  void import(String name, String text) {
    final wg = text.contains('[Interface]');
    imported.add(Server(name: name, ip: 'custom', country: 'Imported', config: text, wireGuard: wg));
    notifyListeners(); // kept in memory only: configs contain private keys
  }

  Future<void> connect(Server s) async {
    if (stage != Stage.off) await disconnect();
    await refreshIp();
    current = s; error = null; _stage(Stage.connecting);
    _timeout = Timer(const Duration(seconds: 30), () async {
      await disconnect(); error = 'Timed out. Try another server.'; notifyListeners();
    });
    try { await tunnel.connect(s, excluded); }
    catch (e) { _timeout?.cancel(); error = '$e'; _stage(Stage.off); }
  }

  Future<void> quickConnect() async {
    if (preferWg) {
      final w = imported.where((s) => s.wireGuard);
      if (w.isEmpty) { error = 'VPNGate has no WireGuard servers. Import a .conf.'; notifyListeners(); return; }
      return connect(w.first);
    }
    if (servers.isEmpty) await loadServers();
    if (servers.isEmpty) return;
    final top = ([...servers]..sort((a, b) => a.ping.compareTo(b.ping))).take(15).toList();
    final ms = await Future.wait(top.map(probe));
    var best = 0;
    for (var i = 1; i < top.length; i++) {
      if ((ms[i] ?? 1 << 30) < (ms[best] ?? 1 << 30)) best = i;
    }
    await connect(top[best]);
  }

  Future<void> disconnect() async {
    _timeout?.cancel();
    await tunnel.disconnect();
    _stage(Stage.off);
  }

  void _stage(Stage s) {
    if (s == stage) return;
    stage = s;
    if (s == Stage.on) {
      _timeout?.cancel();
      since = DateTime.now();
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => notifyListeners());
      Future.delayed(const Duration(seconds: 2), refreshIp);
    } else if (s == Stage.off) {
      _clock?.cancel(); since = null; down = []; up = []; _rx = _tx = 0;
      Future.delayed(const Duration(seconds: 2), refreshIp);
    }
    notifyListeners();
  }
}
