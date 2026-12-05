import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:flutter_test/flutter_test.dart';

final a = FiyatAyarlari();

Kalem k(Urun u, int en, int boy, [int adet = 1, Map<String, int> s = const {}]) =>
    Kalem(id: '1', urun: u, etiket: 'P1', enMm: en, boyMm: boy, adet: adet, secimler: s);

int satir(KalemSonucu r, String bas) => r.satirlar.firstWhere((s) => s.ad.startsWith(bas)).kurus;

void main() {
  test('Pencere m²: alan × birim fiyat + giderler + kâr', () {
    final r = kalemHesapla(k(pencere, 1500, 1200), a);
    expect(satir(r, 'Malzeme'), 630000); // 1.8 m² × 3500 TL
    expect(satir(r, 'Fire'), 50400);
    expect(satir(r, 'İşçilik'), 72000);
    expect(satir(r, 'Montaj'), 30000);
    expect(satir(r, 'Aksesuar'), 65000);
    const maliyet = 630000 + 65000 + 50400 + 72000 + 30000;
    expect(r.netKurus, maliyet + (maliyet * 0.25).round());
  });

  test('Pencere mtül: çevre + orta kayıt', () {
    final m = a.kopya(urunFiyatlari: {'pencere': const UrunFiyati(Birim.mtul, 100000)});
    expect(satir(kalemHesapla(k(pencere, 1000, 1000), m), 'Malzeme'), 400000);
    expect(satir(kalemHesapla(k(pencere, 1000, 1000, 1, {'Kasa / orta kayıt': 1}), m), 'Malzeme'), 500000);
    expect(satir(kalemHesapla(k(pencere, 1000, 1000, 1, {'Kasa / orta kayıt': 2}), m), 'Malzeme'), 600000);
  });

  test('Alüminyum katsayısı ve monoblok eki', () {
    final alu = kalemHesapla(k(pencere, 1500, 1200, 1, {'Sistem': 1, 'Panjur': 2}), a);
    expect(satir(alu, 'Malzeme'), (630000 * 1.35).round());
    expect(satir(alu, 'Aksesuar'), 65000 + 400000);
  });

  test('Küçük ölçüde minimum 1 m² uygulanır', () {
    expect(satir(kalemHesapla(k(pencere, 500, 500), a), 'Malzeme'), 350000);
  });

  test('Küpeşte mtül = en', () {
    expect(satir(kalemHesapla(k(kupeste, 2500, 1000, 1, {'Dolgu': 1, 'Kullanım': 0}), a), 'Malzeme'), 700000);
  });

  test('Doğrusal üründe boy yok sayılır, işçilik metre bazlı', () {
    final a1 = kalemHesapla(k(kupeste, 2500, 0), a);
    final a2 = kalemHesapla(k(kupeste, 2500, 7000), a);
    expect(a1.netKurus, a2.netKurus);
    expect(satir(a1, 'İşçilik'), 100000); // 2.5 m × 400 TL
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
}
