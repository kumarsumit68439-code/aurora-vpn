class Server {
  final String name, ip, country, code, config;
  final int ping, sessions;
  final bool wireGuard;
  Server({required this.name, required this.ip, required this.country, required this.config,
      this.code = '', this.ping = 0, this.sessions = 0, this.wireGuard = false});
  String get flag => code.length != 2 ? '🌐'
      : String.fromCharCodes(code.toUpperCase().codeUnits.map((c) => c + 127397));
}
