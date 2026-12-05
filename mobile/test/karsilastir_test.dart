import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/karsilastir.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final a = FiyatAyarlari();
  final pozlar = [
    Kalem(id: '1', urun: pencere, etiket: 'P1', enMm: 1500, boyMm: 1400, adet: 1, secimler: {}),
    Kalem(id: '2', urun: pencere, etiket: 'P2', enMm: 1200, boyMm: 1400, adet: 2, secimler: {}),
    Kalem(id: '3', urun: kupeste, etiket: 'K1', enMm: 3000, boyMm: 0, adet: 1, secimler: {}),
  ];

  test('Senaryolar sıralı pahalanır', () {
    final r = karsilastir(pozlar, a, 24);
    expect(r, hasLength(3));
    expect(r[1].toplam, greaterThan(r[0].toplam));
    expect(r[2].toplam, greaterThan(r[1].toplam));
  });

  test('Toplam = daire başı net × daire + nakliye bir kez, KDV dahil', () {
    final r = karsilastir(pozlar, a, 10).first;
    final net = teklifHesapla(pozlar, a.kopya(nakliye: 0)).araToplam * 10 + a.nakliye;
    expect(r.toplam, net + (net * 0.2).round());
  });

  test('Senaryo grubu olmayan kalemi değiştirmez', () {
    final k = senaryoUygula(pozlar[2], varsayilanSenaryolar[2]);
    expect(k.secimler, isEmpty);
  });

  test('Boş poz listesi ve geçersiz daire sayısı', () {
    expect(karsilastir([], a, 5).first.toplam, 0);
    expect(karsilastir(pozlar, a, 0).first.toplam, karsilastir(pozlar, a, 1).first.toplam);
  });
}
