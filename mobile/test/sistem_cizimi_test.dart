import 'dart:math';

import 'package:aluvizyon/domain/el_cizimi.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:aluvizyon/state/uygulama.dart';
import 'package:aluvizyon/ui/kalem_ekrani.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Cizgi el(List<(double, double)> k, int tohum) {
  final r = Random(tohum);
  double t() => (r.nextDouble() - 0.5) * 6;
  return [
    for (var i = 0; i + 1 < k.length; i++)
      for (var j = 0; j <= 20; j++) Point(k[i].$1 + (k[i + 1].$1 - k[i].$1) * j / 20 + t(), k[i].$2 + (k[i + 1].$2 - k[i].$2) * j / 20 + t()),
  ];
}

const r = Rectangle<double>(50, 50, 300, 240);
String? isaret(String urun, List<(double, double)> k, int tohum) => cepheEkle(urun, r, Eksen.bos, el(k, tohum), 3000).secim;

void main() {
  test('Balkon planı: düz, L, U; yön ve titreme fark etmez', () {
    for (var i = 0; i < 100; i++) {
      expect(planOku(el([(40, 100), (340, 106)], i)), hasLength(2), reason: '$i');
      final l = planOku(el([(340, 100), (60, 104), (58, 300)], i))!;
      expect(l, hasLength(3), reason: '$i');
      expect(l.first.x, lessThan(l.last.x));
      expect(planOku(el([(60, 300), (60, 100), (340, 100), (340, 300)], i)), hasLength(4), reason: '$i');
    }
    expect(planOku(el([(60, 300), (60, 100), (200, 100), (200, 200), (340, 200)], 1)), isNull);
  });

  test('Balkona ucundan cephe eklenir; kısa kesen çizgi cam ayrımıdır', () {
    var p = planOku(el([(60, 100), (340, 100)], 1))!;
    expect(camAyrimiMi(el([(200, 85), (200, 115)], 2), p), isTrue);
    expect(camAyrimiMi(el([(200, 140), (200, 170)], 2), p), isFalse);
    p = planOku(el([(342, 104), (340, 300)], 3), p)!;
    expect(p, hasLength(3));
    p = planOku(el([(60, 300), (62, 104)], 4), p)!;
    expect(p, hasLength(4));
    expect(planOku(el([(60, 300), (200, 300)], 5), p), isNull);
  });

  test('Cam dağıtımı toplamı korur, her cepheye en az bir cam verir', () {
    for (final cs in [[3000], [3000, 1000], [1000, 4000, 900], [300, 300, 9000]]) {
      for (var n = cs.length; n < 30; n++) {
        final d = camDagit(n, cs);
        expect(d.reduce((a, b) => a + b), n);
        expect(d.every((v) => v >= 1), isTrue, reason: '$cs $n $d');
      }
    }
  });

  test('Küpeşte hattı: düz, merdiven, basamaklı', () {
    for (var i = 0; i < 50; i++) {
      expect(hatOku(el([(40, 200), (340, 212)], i))!.egimli, isFalse);
      expect(hatOku(el([(40, 300), (340, 150)], i))!.egimli, isTrue);
      expect(hatOku(el([(40, 300), (140, 300), (140, 230), (240, 230), (240, 160), (340, 160)], i))!.egimli, isTrue);
      expect(hatOku(el([(40, 100), (340, 100), (340, 180), (40, 180), (40, 104)], i))!.egimli, isFalse);
    }
    expect(hatOku(el([(100, 50), (110, 300)], 1)), isNull);
  });

  test('Cephe işaretleri sisteme göre okunur', () {
    for (var i = 0; i < 50; i++) {
      expect(isaret('seksiyonel', [(150, 285), (150, 110), (230, 110), (230, 285)], i), 'Var');
      expect(isaret('kis_bahcesi', [(150, 285), (150, 110), (230, 110), (230, 285), (150, 285)], i), 'Ön');
      expect(isaret('kis_bahcesi', [(165, 285), (165, 110), (215, 110), (215, 285)], i), 'Ön');
      expect(isaret('kepenk', [(55, 90), (345, 92)], i), 'Ön ve arka kutu');
      expect(isaret('kompozit', [(55, 110), (345, 112)], i), 'Tüm cephe');
      expect(isaret('kompozit', [(140, 80), (260, 80), (260, 120), (140, 120), (140, 82)], i), 'Kapı üstü');
      expect(isaret('sineklik', [(330, 70), (70, 170), (330, 270)], i), 'Menteşeli');
      expect(isaret('sineklik', [(100, 170), (300, 172)], i), 'Sürme');
      expect(isaret('sineklik', [(200, 80), (200, 260)], i), 'Stor');
      expect(isaret('sineklik', [(80, 200), (110, 120), (140, 200), (170, 120), (200, 200), (230, 120), (260, 200)], i), 'Plise');
    }
    final k = cepheEkle('kis_bahcesi', r, Eksen.bos, el([(150, 55), (150, 285)], 1), 3000);
    expect(k.dikey!.konumlar(3000).single, closeTo(1000, 40));
    expect(cepheEkle('zip_perde', r, Eksen.bos, el([(150, 55), (150, 285)], 1), 3000).uyari, isNotNull);
  });

  group('Ekran', () {
    late Uygulama u;
    Future<void> ac(WidgetTester t, Urun urun) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      u = Uygulama();
      await u.yukle();
      await t.pumpWidget(MaterialApp(home: KalemEkrani(u: u, urun: urun)));
      await t.tap(find.byKey(const Key('elle_ciz')));
      await t.pumpAndSettle();
    }

    Future<void> ciz(WidgetTester t, List<(double, double)> k) async {
      final o = t.getTopLeft(find.byKey(const Key('ciz_alan')));
      final c = el(k, 7);
      final g = await t.startGesture(o + Offset(c.first.x, c.first.y));
      for (final p in c.skip(1)) {
        await g.moveTo(o + Offset(p.x, p.y));
      }
      await g.up();
      await t.pumpAndSettle();
    }

    Future<Kalem> kaydet(WidgetTester t) async {
      await t.tap(find.byKey(const Key('ciz_kullan')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('kalem_ekle')));
      await t.pumpAndSettle();
      return u.kalemler.single;
    }

    const dis = [(50.0, 60.0), (350.0, 60.0), (350.0, 300.0), (50.0, 300.0), (50.0, 64.0)];

    testWidgets('Cam balkon L: ikinci cephe ve cam adedi kaleme geçer', (t) async {
      await ac(t, camBalkon);
      await ciz(t, [(60, 300), (60, 100), (340, 100)]);
      await t.enterText(find.byKey(const Key('ciz_en')), '1800');
      await t.enterText(find.byKey(const Key('ciz_en2')), '3200');
      await t.pumpAndSettle();
      await ciz(t, [(200, 85), (200, 115)]);
      final k = await kaydet(t);
      expect(k.cepheler, [1800, 3200]);
      expect(k.camAdedi, 3);
    });

    testWidgets('Küpeşte eğik çizilince merdiven olur, geri al düzeltir', (t) async {
      await ac(t, kupeste);
      await ciz(t, [(40, 300), (340, 300)]);
      await ciz(t, [(40, 300), (340, 150)]);
      await t.tap(find.byKey(const Key('ciz_geri')));
      await t.pumpAndSettle();
      await ciz(t, [(40, 300), (340, 150)]);
      expect((await kaydet(t)).secimAdi('Kullanım', ''), startsWith('Merdiven'));
    });

    testWidgets('Kış bahçesi: kutu profil ve ön kapı', (t) async {
      await ac(t, kisBahcesi);
      await ciz(t, dis);
      await ciz(t, [(150, 64), (150, 296)]);
      await ciz(t, [(210, 296), (210, 120), (290, 120), (290, 296)]);
      final k = await kaydet(t);
      expect(k.dikeyOlculer, hasLength(1));
      expect(k.dikeyOlculer.single, closeTo(500, 30));
      expect(k.secimAdi('Kapı yeri', ''), 'Ön');
    });

    for (final urun in [kepenk, seksiyonelKapi, otomatikGecis, kompozit, zipPerde, tavanZip, sineklik, giyotin, surmeBalkon, ruzgarKirici]) {
      testWidgets('${urun.ad}: çizilir ve teklife eklenir', (t) async {
        await ac(t, urun);
        await ciz(t, sistemCizimi(urun.id) == SistemCizimi.cephe ? dis : [(50, 200), (340, 200)]);
        final k = await kaydet(t);
        expect(k.urun.id, urun.id);
        expect((k.enMm, k.boyMm), (1500, 1200));
      });
    }
  });
}
