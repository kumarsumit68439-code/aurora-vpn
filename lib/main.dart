import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'providers/app.dart';
import 'screens/home.dart';
import 'screens/servers.dart';
import 'screens/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ChangeNotifierProvider(create: (_) => App(prefs), child: const Root()));
}

ThemeData themeFor(int i) {
  final dark = i != 0;
  final bg = [const Color(0xFFF6F5FB), const Color(0xFF0A0A0F), const Color(0xFF1C1E26)][i];
  final card = [Colors.white, const Color(0xFF15151D), const Color(0xFF262934)][i];
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF6D4AFF),
      brightness: dark ? Brightness.dark : Brightness.light).copyWith(surface: bg);
  return ThemeData(colorScheme: scheme, scaffoldBackgroundColor: bg, cardColor: card,
      navigationBarTheme: NavigationBarThemeData(backgroundColor: card),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: card));
}

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}
class _RootState extends State<Root> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: themeFor(context.select<App, int>((a) => a.theme)),
    home: Scaffold(
      body: SafeArea(child: [const Home(), Servers(() => setState(() => tab = 0)), const Settings()][tab]),
      bottomNavigationBar: NavigationBar(selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i), destinations: const [
        NavigationDestination(icon: Icon(Icons.shield), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.public), label: 'Servers'),
        NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
      ]),
    ),
  );
}
