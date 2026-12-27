import 'package:aluvizyon/main.dart';
import 'package:aluvizyon/state/uygulama.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Uygulama u;

  Future<void> ac(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    u = Uygulama();
    await u.yukle();
    await t.pumpWidget(AluVizyonApp(uygulama: u));
    await t.tap(find.byKey(const Key('proje_ev')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('urun_pencere')));
    await t.pumpAndSettle();
  }

  Future<void> cizimeGir(WidgetTester t) async {
    await t.ensureVisible(find.byKey(const Key('elle_ciz')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('elle_ciz')));
    await t.pumpAndSettle();
  }

  Offset nokta(WidgetTester t, double x, double y) => t.getTopLeft(find.byKey(const Key('ciz_alan'))) + Offset(x, y);

  Future<void> ciz(WidgetTester t, List<Offset> k) async {
    final g = await t.startGesture(nokta(t, k.first.dx, k.first.dy));
    for (var i = 0; i + 1 < k.length; i++) {
      for (var j = 1; j <= 15; j++) {
        final p = Offset.lerp(k[i], k[i + 1], j / 15)! + Offset(j.isEven ? 1.5 : -1.5, j % 3 - 1);
        await g.moveTo(nokta(t, p.dx, p.dy));
      }
    }
    await g.up();
    await t.pumpAndSettle();
  }

  const cerceve = [Offset(50, 80), Offset(350, 76), Offset(352, 320), Offset(48, 322), Offset(50, 84)];
  bool acik(WidgetTester t) => t.widget<FilledButton>(find.byKey(const Key('ciz_kullan'))).enabled;

  testWidgets('Çiz → düzelt → kullan → teklife ekle → yeniden aç', (t) async {
    await ac(t);
    await cizimeGir(t);
    expect(acik(t), isFalse);
    await ciz(t, cerceve);
    expect(acik(t), isTrue);
    await ciz(t, const [Offset(152, 80), Offset(149, 318)]);
    await ciz(t, const [Offset(251, 80), Offset(253, 318)]);
    await ciz(t, const [Offset(240, 95), Offset(160, 200), Offset(240, 305)]);
    // Kayda dokun, ölçüsünü yaz.
    await t.tapAt(nokta(t, 150, 200));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('kayit_mm')), '437');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('kayit_tamam')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('ciz_kullan')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('kalem_ekle')));
    await t.pumpAndSettle();
    final k = u.kalemler.single;
    expect((k.enMm, k.boyMm, k.dikeyKayit, k.yatayKayit), (1500, 1200, 2, 0));
    expect(k.dikeyOlculer, [437, 1000]);
    expect(k.kanatBolmeleri, [1]);
    expect(k.secimAdi('Kanat', ''), 'Açılır (sol menteşe)');
    expect(k.secimAdi('Form', ''), 'Düz');
  });

  testWidgets('Eğimli çizim boy değişince oranını korur; geri al ve temizle çalışır', (t) async {
    await ac(t);
    await cizimeGir(t);
    await ciz(t, const [Offset(50, 200), Offset(350, 80), Offset(350, 320), Offset(50, 320), Offset(50, 204)]);
    TextField alan(String k) => t.widget<TextField>(find.byKey(Key(k)));
    final sag = int.parse(alan('ciz_sag').controller!.text);
    expect(sag, closeTo(2400, 150));
    await t.enterText(find.byKey(const Key('ciz_boy')), '600');
    await t.pumpAndSettle();
    expect(int.parse(alan('ciz_sag').controller!.text), closeTo(sag / 2, 10));
    await ciz(t, const [Offset(200, 145), Offset(200, 318)]);
    await t.tap(find.byKey(const Key('ciz_geri')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('ciz_kullan')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('kalem_ekle')));
    await t.pumpAndSettle();
    final k = u.kalemler.single;
    expect(k.egimliMi, isTrue);
    expect((k.boyMm, k.dikeyKayit), (600, 0));
    expect(k.sagBoy, closeTo(sag / 2, 10));
  });

  testWidgets('Taşı: kayıt sürüklenir; ekrana dönünce çizim yerinde durur', (t) async {
    await ac(t);
    await cizimeGir(t);
    await ciz(t, cerceve);
    await ciz(t, const [Offset(200, 80), Offset(200, 318)]);
    await t.tap(find.text('Taşı'));
    await t.pumpAndSettle();
    await ciz(t, const [Offset(200, 200), Offset(260, 200)]);
    await t.tap(find.byKey(const Key('ciz_kullan')));
    await t.pumpAndSettle();
    await cizimeGir(t);
    expect(acik(t), isTrue);
    await t.tap(find.byKey(const Key('ciz_kullan')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('kalem_ekle')));
    await t.pumpAndSettle();
    final k = u.kalemler.single;
    expect(k.dikeyOlculer.single, closeTo(1050, 30));
    expect(k.dikeyOlculer.single % 10, 0);
  });

  testWidgets('Sol ve sağ kanat ile yarım kayıt teklife geçer, yeniden açılınca durur', (t) async {
    await ac(t);
    await cizimeGir(t);
    await ciz(t, cerceve);
    await ciz(t, const [Offset(200, 80), Offset(200, 318)]);
    await ciz(t, const [Offset(204, 150), Offset(345, 150)]);
    await ciz(t, const [Offset(190, 95), Offset(65, 200), Offset(190, 305)]);
    await ciz(t, const [Offset(212, 165), Offset(340, 235), Offset(212, 308)]);
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('ciz_kullan')));
      await t.pumpAndSettle();
      if (i == 0) await cizimeGir(t);
    }
    await t.tap(find.byKey(const Key('kalem_ekle')));
    await t.pumpAndSettle();
    final k = u.kalemler.single;
    expect((k.dikeyKayit, k.yatayKayit), (1, 1));
    expect(k.izgara.parcalar(false, 0), [1]);
    expect([for (final i in k.kanatlar) k.kanatAdi(i)], ['Açılır (sol menteşe)', 'Açılır (sağ menteşe)']);
  });
}
