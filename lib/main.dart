// Geçici giriş noktası. Ekranlar arayüz kümesinde eklenecek.
import 'package:flutter/material.dart';

void main() => runApp(const NobetDevriApp());

class NobetDevriApp extends StatelessWidget {
  const NobetDevriApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NöbetDevri',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B5563)),
      ),
      home: const Scaffold(
        body: Center(child: Text('NöbetDevri')),
      ),
    );
  }
}
