import 'package:flutter/material.dart';

import 'ui/olcu_ekrani.dart';

void main() => runApp(const AluVizyonApp());

class AluVizyonApp extends StatelessWidget {
  const AluVizyonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AluVizyon Pro',
      theme: ThemeData(colorSchemeSeed: Colors.blueGrey, useMaterial3: true),
      home: const OlcuEkrani(),
    );
  }
}
