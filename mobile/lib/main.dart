import 'dart:async';

import 'package:flutter/material.dart';

import 'data/sunucu.dart';
import 'state/oturum.dart';
import 'state/uygulama.dart';
import 'ui/ana_ekran.dart';
import 'ui/giris_ekrani.dart';
import 'ui/tema.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Tarayıcıdaki deneme linki için: --dart-define=GIRISSIZ=true
  const girissiz = bool.fromEnvironment('GIRISSIZ');
  runApp(AluVizyonApp(
    uygulama: Uygulama()..yukle(),
    oturum: girissiz ? null : Oturum(hesapServisi()),
  ));
}

/// [oturum] verilirse uygulama yalnız aboneliği geçerli kullanıcıya açılır.
/// Verilmezse (deneme sürümü, testler) giriş istenmez.
class AluVizyonApp extends StatefulWidget {
  const AluVizyonApp({super.key, required this.uygulama, this.oturum});
  final Uygulama uygulama;
  final Oturum? oturum;

  @override
  State<AluVizyonApp> createState() => _AluVizyonAppState();
}

class _AluVizyonAppState extends State<AluVizyonApp> with WidgetsBindingObserver {
  /// İptal ve iade, açık duran uygulamada en geç bu sürede fark edilir.
  static const _aralik = Duration(minutes: 15);
  Timer? _zaman;

  /// Verileri yüklenmiş kullanıcı; başkası girince yeniden yüklenir.
  String? _yuklenen;

  @override
  void initState() {
    super.initState();
    final o = widget.oturum;
    if (o == null) return;
    WidgetsBinding.instance.addObserver(this);
    o.addListener(_oturumDegisti);
    _zaman = Timer.periodic(_aralik, (_) => o.kontrol());
    o.baslat();
  }

  @override
  void dispose() {
    _zaman?.cancel();
    widget.oturum?.removeListener(_oturumDegisti);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.oturum?.kontrol();
  }

  Future<void> _oturumDegisti() async {
    final o = widget.oturum!;
    final id = o.kullaniciId;
    if (o.ekran == OturumEkrani.acik && id != null && id != _yuklenen) {
      await widget.uygulama.yukle(hesap: id);
      _yuklenen = id;
    }
    if (mounted) setState(() {});
  }

  /// Açık değilse gösterilecek ekran. Bütün sayfaların yerine geçer; böylece
  /// kullanım sırasında gelen iptal, açık olan sayfayı da kapatır.
  Widget? _kapi() {
    final o = widget.oturum;
    if (o == null) return null;
    return switch (o.ekran) {
      OturumEkrani.acik when o.kullaniciId == _yuklenen => null,
      OturumEkrani.acik || OturumEkrani.yukleniyor => const Scaffold(body: Center(child: CircularProgressIndicator())),
      OturumEkrani.giris => GirisEkrani(key: const ValueKey('giris'), o: o),
      OturumEkrani.kilitli => KilitEkrani(key: const ValueKey('kilit'), o: o),
    };
  }

  @override
  Widget build(BuildContext context) {
    final kapi = _kapi();
    return MaterialApp(
      title: 'AluVizyon Pro',
      debugShowCheckedModeBanner: false,
      theme: koyuTema(),
      home: AnaEkran(u: widget.uygulama, o: widget.oturum),
      builder: (_, sayfa) => kapi == null
          ? sayfa!
          : Navigator(
              pages: [MaterialPage(child: kapi)],
              onDidRemovePage: (_) {},
            ),
    );
  }
}
