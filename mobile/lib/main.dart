import 'package:flutter/material.dart';

import 'state/uygulama.dart';
import 'ui/ana_ekran.dart';
import 'ui/tema.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final u = Uygulama()..yukle();
  runApp(AluVizyonApp(uygulama: u));
}

class AluVizyonApp extends StatelessWidget {
  const AluVizyonApp({super.key, required this.uygulama});
  final Uygulama uygulama;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AluVizyon Pro',
      debugShowCheckedModeBanner: false,
      theme: koyuTema(),
      home: AnaEkran(u: uygulama),
    );
  }
}
