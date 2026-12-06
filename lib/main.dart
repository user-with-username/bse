import 'package:flutter/material.dart';

import 'ui/screens/main_screen/main_screen.dart';
import 'core/sc/sc_fonts.dart';
import 'core/storage/settings_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsStorage.init();
  await ScFonts.preload();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const MainScreen(),
    );
  }
}
