import 'package:aluvizyon/domain/fiyat.dart';
import 'package:aluvizyon/domain/olcu.dart';
import 'package:flutter_test/flutter_test.dart';

OlcuKaydi k(UrunAilesi a, int g, int y, [int adet = 1]) => OlcuKaydi(
    id: '1', etiket: 't', aile: a, genislikMm: g, yukseklikMm: y, adet: adet);

void main() {
  test('PVC alan × fiyat + KDV', () {
    final r = fiyatHesapla(k(UrunAilesi.pvcPencere, 1500, 1200, 2));
    expect(r.miktar, closeTo(3.6, 1e-9));
    expect(r.araToplamKurus, 1260000);
    expect(r.kdvKurus, 252000);
    expect(r.toplamKurus, 1512000);
  });

  test('PVC minimum 1 m² uygulanır', () {
    final r = fiyatHesapla(k(UrunAilesi.pvcPencere, 500, 500));
    expect(r.miktar, 1.0);
    expect(r.araToplamKurus, 350000);
  });

  test('Küpeşte metre × fiyat', () {
    final r = fiyatHesapla(k(UrunAilesi.kupeste, 2500, 1000));
    expect(r.miktar, 2.5);
    expect(r.araToplamKurus, 700000);
  });

  test('Ölçü doğrulama', () {
    expect(olcuHatasi(100, 1000, 1), isNotNull);
    expect(olcuHatasi(1000, 1000, 0), isNotNull);
    expect(olcuHatasi(1000, 1000, 1), isNull);
  });

  test('TL biçimi', () {
    expect(tlYaz(1512000), '15.120,00 TL');
  });
}
