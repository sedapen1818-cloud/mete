import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:aluvizyon/domain/ral.dart';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

final a = FiyatAyarlari();

Kalem k(Urun u, int en, int boy, [int adet = 1, Map<String, int> s = const {}]) =>
    Kalem(id: '1', urun: u, etiket: 'P1', enMm: en, boyMm: boy, adet: adet, secimler: s);

int satir(KalemSonucu r, String bas) => r.satirlar.firstWhere((s) => s.ad.startsWith(bas)).kurus;

void main() {
  test('PVC pencere: ortak mtül + cam m² + giderler + kâr', () {
    final r = kalemHesapla(k(pencere, 1500, 1200), a);
    expect(satir(r, 'Malzeme'), 135000 + 178200); // 5.4 mtül × 250 TL + 1.8 m² × 900 TL + %10 cam firesi
    expect(satir(r, 'Fire'), (313200 * 0.08).round());
    const maliyet = 313200 + 65000 + 25056 + 72000 + 30000;
    expect(r.netKurus, maliyet + (maliyet * 0.25).round());
  });

  test('Orta kayıt mtülü artırır', () {
    expect(satir(kalemHesapla(k(pencere, 1000, 1000), a), 'Malzeme'), 100000 + 99000);
    Kalem kk(int d, int y) => Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 1000, boyMm: 1000, adet: 1, secimler: const {}, dikeyKayit: d, yatayKayit: y);
    expect(satir(kalemHesapla(kk(1, 0), a), 'Malzeme'), 125000 + 99000);
    expect(satir(kalemHesapla(kk(1, 1), a), 'Malzeme'), 150000 + 99000);
    expect(satir(kalemHesapla(kk(3, 2), a), 'Malzeme'), 225000 + 99000);
  });

  test('Kayıtlar standart olarak ortalanır, girilen ölçü önceliklidir', () {
    final x = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 3000, boyMm: 1500, adet: 1, secimler: const {}, dikeyKayit: 2, yatayKayit: 1, dikeyOlculer: const [800]);
    expect(x.dikeyKonumlar, [800, 2000]);
    expect(x.yatayKonumlar, [750]);
    expect(Kalem.fromJson(Map<String, dynamic>.from(x.toJson()))!.dikeyOlculer, [800]);
  });

  test('Alüminyum: mtül × kg/m × kg fiyatı; monoblok eki', () {
    final alu = kalemHesapla(k(pencere, 1500, 1200, 1, {'Sistem': 1, 'Panjur': 2}), a);
    expect(satir(alu, 'Malzeme'), (5.4 * 1.1 * 30000).round() + 178200);
    expect(satir(alu, 'Aksesuar'), 65000 + 400000);
    expect(alu.aciklama, contains('kg'));
  });

  test('Alüminyum kapı tipi alüminyum sayılır', () {
    final kk = k(kapi, 1000, 2100, 1, {'Tip': 1});
    expect(kk.aluminyumMu, isTrue);
    expect(k(kapi, 1000, 2100).aluminyumMu, isFalse);
  });

  test('Küpeşte mtül = en', () {
    expect(satir(kalemHesapla(k(kupeste, 2500, 1000, 1, {'Dolgu': 4, 'Kullanım': 0}), a), 'Malzeme'), 700000);
  });

  test('Doğrusal üründe boy yok sayılır, işçilik metre bazlı', () {
    final a1 = kalemHesapla(k(kupeste, 2500, 0), a);
    final a2 = kalemHesapla(k(kupeste, 2500, 7000), a);
    expect(a1.netKurus, a2.netKurus);
    expect(satir(a1, 'İşçilik'), 100000); // 2.5 m × 400 TL
  });

  test('Marka ve seri grupları; ısı yalıtımlı seri profili pahalandırır', () {
    expect(pencere.gruplar.any((g) => g.ad == 'Marka'), isTrue);
    final iy = kalemHesapla(k(pencere, 1500, 1200, 1, {'Seri': 1}), a);
    expect(satir(iy, 'Malzeme'), (135000 * 1.25).round() + 178200);
  });

  test('Cam tipi yalnız camı etkiler; cam firesi eklenir', () {
    final temper = pencere.gruplar.firstWhere((g) => g.ad == 'Cam').secenekler.indexWhere((x) => x.ad.startsWith('8 mm'));
    final r = kalemHesapla(k(pencere, 1500, 1200, 1, {'Cam': temper}), a);
    expect(satir(r, 'Malzeme'), 135000 + (1.8 * 90000 * 1.15 * 1.1).round());
    expect(r.aciklama, contains('8 mm temperli'));
  });

  test('Cam rengi yalnız camı etkiler', () {
    final fume = kalemHesapla(k(pencere, 1500, 1200, 1, {'Cam rengi': 1}), a);
    expect(satir(fume, 'Malzeme'), 135000 + (1.8 * 90000 * 1.15 * 1.1).round());
  });

  test('RAL kataloğu: kod bulunur', () {
    expect(ralBul('RAL 7016')!.ad, 'Antrasit gri');
    expect(ralBul('0000'), isNull);
    expect(ralKatalogu.map((r) => r.kod).toSet().length, ralKatalogu.length);
  });

  test('Kepenk: motor eki ve kumanda fiyatı', () {
    final m = kepenk.gruplar.firstWhere((g) => g.ad == 'Motor').secenekler.indexWhere((x) => x.ad == '70 seri 100 Nm');
    final r = kalemHesapla(k(kepenk, 3000, 2500, 1, {'Motor': m, 'Kontrol': 1}), a);
    expect(satir(r, 'Aksesuar'), 65000 + 750000 + 75000);
  });

  test('Demir kepenk özel fiyatla hesaplanır', () {
    final kk = Kalem(id: '1', urun: kepenk, etiket: 'K', enMm: 3000, boyMm: 2500, adet: 2,
        secimler: {'Malzeme': 2}, ozelFiyatKurus: 1500000);
    expect(kk.ozelFiyatli, isTrue);
    expect(satir(kalemHesapla(kk, a), 'Malzeme'), 3000000);
    expect(Kalem.fromJson(kk.toJson())!.ozelFiyatKurus, 1500000);
  });

  test('Otomatik geçiş ve seksiyonel kapı her projede var', () {
    expect(k(seksiyonelKapi, 3000, 2400).panelSayisi, 4);
    for (final p in projeTurleri) {
      final alt = p.urunler.expand((u) => [u, ...u.altUrunler]);
      expect(alt.contains(otomatikGecis), isTrue, reason: p.ad);
      expect(alt.contains(seksiyonelKapi), isTrue, reason: p.ad);
    }
  });

  test('RAL kodu özete yazılır', () {
    final renk = pencere.gruplar.firstWhere((g) => g.ad == 'Renk');
    final i = renk.secenekler.indexWhere((s) => s.ad.startsWith('RAL'));
    final kk = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 1000, boyMm: 1000, adet: 1,
        secimler: {'Renk': i}, ralKodu: '7016');
    expect(kk.ozet, contains('RAL 7016'));
  });

  test('Teklif: nakliye bir kez, KDV ara toplama', () {
    final t = teklifHesapla([k(pencere, 1500, 1200), k(kupeste, 2000, 1000)], a);
    final net = t.kalemler.fold<int>(0, (s, x) => s + x.netKurus);
    expect(t.araToplam, net + 25000);
    expect(t.kdv, (t.araToplam * 0.2).round());
    expect(teklifHesapla([], a).toplam, 0);
  });

  test('Ölçü doğrulama', () {
    expect(olcuHatasi(OlcuTipi.dograma, 100, 1000, 1), isNotNull);
    expect(olcuHatasi(OlcuTipi.dograma, 1000, null, 1), isNotNull);
    expect(olcuHatasi(OlcuTipi.dogrusal, 1000, null, 1), isNull);
    expect(olcuHatasi(OlcuTipi.dograma, 1000, 1000, 0), isNotNull);
  });

  test('Ayarlar: bozuk veri varsayılana döner, gidiş-dönüş korunur', () {
    expect(FiyatAyarlari.decode('bozuk').nakliye, 25000);
    expect(FiyatAyarlari.fromJson({'nakliye': -5, 'karPct': 500}).karPct, 25);
    final m = a.kopya(nakliye: 1, urunFiyatlari: {'kupeste': const UrunFiyati(Birim.m2, 9)});
    final y = FiyatAyarlari.decode(m.encode());
    expect(y.nakliye, 1);
    expect(y.fiyat(kupeste).birim, Birim.m2);
    expect(y.fiyat(kupeste).kurus, 9);
    expect(y.fiyat(pencere).kurus, 350000);
  });

  test('Kalem JSON gidiş-dönüş', () {
    final kk = k(pencere, 1500, 1200, 2, {'Sistem': 1});
    final y = Kalem.fromJson(kk.toJson())!;
    expect(y.urun.id, 'pencere');
    expect(y.secimler['Sistem'], 1);
    expect(Kalem.fromJson({'urun': 'yok'}), isNull);
  });

  test('Para birimi biçimleri', () {
    expect(tlYaz(1512000), '15.120,00 TL');
    expect(paraYaz(1512000, ParaBirimi.eur), '15.120,00 €');
    expect(paraYaz(1512000, ParaBirimi.usd), r'$15,120.00');
    expect(FiyatAyarlari.decode(a.kopya(paraBirimi: ParaBirimi.gel).encode()).paraBirimi, ParaBirimi.gel);
  });

  test('Yeni ürünler katalogda ve fiyatlı', () {
    for (final u in [zipPerde, tavanZip, sineklik, ruzgarKirici]) {
      expect(kalemHesapla(k(u, 2000, 2000), a).netKurus, greaterThan(0));
    }
  });

  test('Pencere sinekliği kanat ölçüsünden, zip doğrama ölçüsünden', () {
    final temel = satir(kalemHesapla(k(pencere, 2000, 1500), a), 'Aksesuar');
    final x = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 2000, boyMm: 1500, adet: 1, secimler: const {'Sineklik': 1}, dikeyKayit: 1);
    expect(x.kanatOlcusu, (1000.0, 1500.0));
    final fs = a.fiyat(sineklik);
    final beklenen = ((fs.birim == Birim.m2 ? 1.5 : 5.0) * fs.kurus).round();
    expect(satir(kalemHesapla(x, a), 'Aksesuar') - temel, beklenen);
    final z = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 2000, boyMm: 1500, adet: 1, secimler: const {'Zip perde': 1});
    final fz = a.fiyat(zipPerde);
    expect(satir(kalemHesapla(z, a), 'Aksesuar') - temel, ((fz.birim == Birim.m2 ? 3.0 : 7.0) * fz.kurus * 1.35).round());
  });

  test('Kanat istenen bölmeye konur, sineklik o bölmeden ölçülür', () {
    final x = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 3000, boyMm: 1500, adet: 1, secimler: const {}, dikeyKayit: 2, kanatBolmeleri: const [1]);
    expect(x.bolmeBul(1500, 700), 1);
    expect(x.kanatOlcusu, (1000.0, 1500.0));
    final v = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 3000, boyMm: 1500, adet: 1, secimler: const {}, dikeyKayit: 2);
    expect(v.kanatlar, [0]);
    expect(Kalem.fromJson(Map<String, dynamic>.from(x.toJson()))!.kanatBolmeleri, [1]);
  });

  test('Eğimli (trapez) doğrama: alan ve çevre sol/sağ yükseklikten', () {
    final x = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 2000, boyMm: 1000, adet: 1, secimler: const {'Form': 1}, sagBoyMm: 200);
    expect(miktar(x, Birim.m2), closeTo(1.2, 1e-9));
    expect(miktar(x, Birim.mtul), closeTo(2 + 1 + 0.2 + sqrt(4 + 0.64), 1e-9));
  });

  test('Kırık köşe: kesilen üçgen alandan düşer, eğik kenar eklenir', () {
    final x = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 2000, boyMm: 1000, adet: 1, secimler: const {'Form': 2}, kirikEnMm: 400, kirikBoyMm: 300);
    expect(x.kirikKose, 1);
    expect(miktar(x, Birim.m2), closeTo(2 - 0.06, 1e-9));
    expect(miktar(x, Birim.mtul), closeTo(6 + 0.5 - 0.7, 1e-9));
  });

  test('İki üst köşesi kırık', () {
    final x = Kalem(id: '1', urun: pencere, etiket: 'P', enMm: 2000, boyMm: 1000, adet: 1, secimler: const {'Form': 4}, kirikEnMm: 400, kirikBoyMm: 300);
    expect(x.kirikKose, 3);
    expect(miktar(x, Birim.m2), closeTo(2 - 0.12, 1e-9));
    expect(miktar(x, Birim.mtul), closeTo(6 + 2 * (0.5 - 0.7), 1e-9));
  });

  test('Ev menüsü: kapı yok, gruplu kutular alt ürünleri taşır', () {
    final ev = projeTurleri.firstWhere((p) => p.id == 'ev');
    expect(ev.urunler.map((u) => u.id), isNot(contains('kapi')));
    expect(kepenkVeKapi.altUrunler.map((u) => u.id), containsAll(['kepenk', 'seksiyonel', 'otomatik_gecis']));
    expect(tumUrunler['ruzgar_kirici'], isNotNull);
  });
}
