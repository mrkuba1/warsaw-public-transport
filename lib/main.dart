import 'package:flutter/material.dart';
import 'package:warsaw_public_transport/pages/home_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Komunikacja WAW',
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      // ciemny motyw wlacza sie sam, jak telefon ma tryb ciemny
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}
