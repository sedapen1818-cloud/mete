import 'package:flutter_test/flutter_test.dart';
import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:aluvizyon/domain/kesim.dart';

void main() {
  Map<String, double> olc(KesimSonucu s) => {for (final p in s.profiller) p.ad: p.olcu};
  const e = 1e-6;

  test('Lotus 22 mm Excel (3000x3000, 100 adet)', () {
    final s = lotusGiyotin22(3000, 3000, 100);
    final o = olc(s);
    expect(o['Motor kutusu (dış)'], 2988);
    expect(o['Motor kutusu (iç)'], 2987);
    expect(o['Orta kanat yan dikme'], closeTo(893.3333333, 1e-6));
    expect(o['Yan dikme rayı dış tırnak 2'], closeTo(1868.6666667, 1e-6));
    expect(o['Yan dikme rayı iç tırnak'], 2845);
    expect(s.toplamKg, closeTo(6007.507233333334, e));
    expect(s.cam.m2, closeTo(784.8022, e));
  });

  test('Giyotin 24 zincirli Excel (3500x3000, 50 adet)', () {
    final s = giyotin24(3500, 3000, zincirli: true, n: 50);
    final o = olc(s);
    expect(o['Tüp motor dış kasa'], 3471);
    expect(o['Kanat dikme'], closeTo(897.3333333, 1e-6));
    expect(o['Kapak profili'], closeTo(1873.6666667, 1e-6));
    expect(s.cam.boy, closeTo(927.3333333, 1e-6));
    expect(s.cam.en, 3361);
    expect(s.cam.adet, 150);
  });

  test('Giyotin 24 kayışlı Excel (3500x2500)', () {
    final s = giyotin24(3500, 2500, zincirli: false);
    final o = olc(s);
    expect(o["3'lü ray dış kasası"], 2345);
    expect(o['Kanat dikme'], closeTo(731.6666667, 1e-6));
    expect(o['Kapak profili'], closeTo(1539.3333333, 1e-6));
    expect(s.cam.boy, closeTo(761.6666667, 1e-6));
    expect(s.cam.en, 3360);
  });

  test('Silinebilir giyotin Excel (1230x2650)', () {
    final s = silinebilirGiyotin(1230, 2650);
    expect(s.toplamKg, closeTo(36.04497066666666, e));
    expect(s.cam.m2, closeTo(2.691451, e));
    expect(olc(s)['Ray kapak'], closeTo(1693.6666667, 1e-6));
  });

  test('5 ray sürme Excel (4430x1605)', () {
    final s = isicamliSurme(4430, 1605, ray: 5);
    expect(s.toplamKg, closeTo(38.37604, e));
    expect(s.cam.m2, closeTo(6.3913836, e));
  });

  test('3 ray sürme Excel (3090x2320)', () {
    final s = isicamliSurme(3090, 2320, ray: 3);
    expect(s.toplamKg, closeTo(24.77553, e));
    expect(s.cam.m2, closeTo(6.5273664, e));
  });

  test('KNN112 düz oluk Excel (6000/4000/2800)', () {
    final s = knn112(6000, 4000, 2800, oval: false);
    final o = olc(s);
    expect(o['Cam kayıt eko'], closeTo(3854.785363064979, 1e-6));
    expect(o['Orta kapak'], closeTo(3947.785363064979, 1e-6));
    expect(o['110x145 ayak'], closeTo(2159.54, 1e-6));
    expect(o['Ön ve arka kapak'], closeTo(929.3333333, 1e-6));
    expect(s.cam.m2, closeTo(22.818199398515578, 1e-6));
  });

  test('KNN112 oval oluk Excel (6000/3500/3550)', () {
    final s = knn112(6000, 3500, 3550, oval: true);
    final o = olc(s);
    expect(o['Cam kayıt eko'], closeTo(3364.1577350394414, 1e-6));
    expect(o['Orta kapak'], closeTo(3454.1577350394414, 1e-6));
    expect(o['110x145 ayak'], closeTo(2960.823777, 1e-6));
    expect(knnAyak(6000), 3);
    expect(knnBolme(6000), 6);
  });

  test('Kesim programı seçilince fiyat kg + cam m² üzerinden', () {
    final k = Kalem(id: '1', urun: giyotin, etiket: 'P1', enMm: 3500, boyMm: 3000, adet: 1, secimler: {'Kesim programı': 1});
    final ks = kalemKesim(k)!;
    final a = FiyatAyarlari();
    final r = kalemHesapla(k, a);
    expect(ks.sistem, 'Giyotin 24 mm zincirli');
    final beklenen = (ks.toplamKg * a.aluKg).round() + (ks.cam.m2 * a.camM2 * (1 + a.camFirePct / 100)).round();
    expect(r.satirlar.first.kurus, beklenen);
  });

  test('Kış bahçesi arka duvar ve üçgen girilebilir', () {
    final k = Kalem(id: '1', urun: kisBahcesi, etiket: 'P', enMm: 6000, boyMm: 3500, adet: 1, secimler: {'Kesim programı': 2}, arkaDuvarMm: 3550);
    expect(kalemKesim(k)!.profiller.firstWhere((p) => p.ad == '110x145 ayak').olcu, closeTo(2960.823777, 1e-6));
    final d = Kalem(id: '2', urun: kisBahcesi, etiket: 'P', enMm: 6000, boyMm: 4000, adet: 1, secimler: {'Kesim programı': 1}, arkaUcgenMm: 500);
    expect(kalemKesim(d)!.profiller.firstWhere((p) => p.ad == '110x145 ayak').olcu, closeTo(2800 - 682.54 - 4 - 51, 1e-6));
    expect(Kalem.fromJson(Map<String, dynamic>.from(k.toJson()))!.arkaDuvarMm, 3550);
  });

  test('L/U sürme ve giyotin: malzeme, cephelerin ayrı ayrı toplamıdır; düz balkon aynı kalır', () {
    for (final urun in [surmeBalkon, giyotin]) {
      Kalem b(int tasarim, int en) => Kalem(id: '1', urun: urun, etiket: '', enMm: en, boyMm: 1500, adet: 2, secimler: {'Tasarım': tasarim}, en2Mm: 1200, en3Mm: 2100);
      double kg(Kalem k) => kalemKesimler(k).fold(0.0, (s, c) => s + c.toplamKg);
      double cam(Kalem k) => kalemKesimler(k).fold(0.0, (s, c) => s + c.cam.m2);
      final tek = [for (final en in [3000, 1200, 2100]) b(0, en)];
      expect(kalemKesimler(tek[0]), hasLength(1));
      expect(kg(b(1, 3000)), closeTo(kg(tek[0]) + kg(tek[1]), 1e-9));
      expect(cam(b(2, 3000)), closeTo(tek.map(cam).reduce((x, y) => x + y), 1e-9));
      int malzeme(Kalem k) => kalemHesapla(k, FiyatAyarlari()).satirlar.first.kurus;
      // Her parça kuruşa ayrı yuvarlandığından birkaç kuruş fark olabilir.
      expect(malzeme(b(2, 3000)), closeTo(tek.map(malzeme).reduce((x, y) => x + y), 6));
    }
  });
}
