import 'package:flutter/material.dart';

import 'ui/screens/main_screen/main_screen.dart';
import 'core/storage/settings_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsStorage.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const MainScreen(),
    );
  }
}
