import 'dart:io';
import 'package:openvpn_flutter/openvpn_flutter.dart';
import 'package:wireguard_flutter/wireguard_flutter.dart';
import '../models/server.dart';

const appId = 'com.example.auroravpn';
enum Stage { off, connecting, on }

class Tunnel {
  void Function(Stage)? onStage;
  void Function(int rx, int tx)? onBytes;
  OpenVPN? _ovpn;
  final _wg = WireGuardFlutter.instance;
  bool _wgReady = false, _usingWg = false;

  Future<void> connect(Server s, List<String> excluded) async {
    _usingWg = s.wireGuard;
    if (s.wireGuard) {
      if (!_wgReady) {
        await _wg.initialize(interfaceName: 'wg0');
        _wg.vpnStageSnapshot.listen((v) => onStage?.call(v == VpnStage.connected
            ? Stage.on : v == VpnStage.disconnected ? Stage.off : Stage.connecting));
        _wgReady = true;
      }
      var conf = s.config;
      if (Platform.isAndroid && excluded.isNotEmpty) {
        conf = conf.replaceFirst('[Interface]',
            '[Interface]\nExcludedApplications = ${excluded.join(', ')}');
      }
      final end = RegExp(r'Endpoint\s*=\s*(\S+)').firstMatch(conf)?[1];
      if (end == null) throw Exception('Config has no Endpoint');
      await _wg.startVpn(serverAddress: end, wgQuickConfig: conf,
          providerBundleIdentifier: '$appId.WGExtension');
    } else {
      if (!Platform.isAndroid && !Platform.isIOS) {
        throw Exception('openvpn_flutter supports Android and iOS only. Import a WireGuard .conf.');
      }
      if (_ovpn == null) {
        _ovpn = OpenVPN(
          onVpnStageChanged: (v, _) => onStage?.call(v == VPNStage.connected
              ? Stage.on : v == VPNStage.disconnected || v == VPNStage.error || v == VPNStage.denied
                  ? Stage.off : Stage.connecting),
          onVpnStatusChanged: (v) => onBytes?.call(
              int.tryParse('${v?.byteIn}') ?? 0, int.tryParse('${v?.byteOut}') ?? 0),
        );
        await _ovpn!.initialize(groupIdentifier: 'group.$appId',
            providerBundleIdentifier: '$appId.VPNExtension', localizedDescription: 'Aurora VPN');
      }
      if (Platform.isAndroid) await _ovpn!.requestPermissionAndroid();
      // VPNGate's public credentials are vpn / vpn.
      await _ovpn!.connect(s.config, s.name, username: 'vpn', password: 'vpn',
          bypassPackages: excluded, certIsRequired: true);
    }
  }

  Future<void> disconnect() async =>
      _usingWg ? await _wg.stopVpn() : _ovpn?.disconnect();
}
