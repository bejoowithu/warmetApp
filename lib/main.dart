import 'package:flutter/material.dart';

import 'pages/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WarmetApp());
}

class WarmetApp extends StatelessWidget {
  const WarmetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WARMET',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFFFFF9F1),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7625),
        ),
      ),
      home: const SplashPage(),
    );
  }
}