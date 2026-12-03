import 'package:flutter/material.dart';
import 'game/server_config_screen.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Battle Royale',
      theme: ThemeData.dark(),
      home: const ServerConfigScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

