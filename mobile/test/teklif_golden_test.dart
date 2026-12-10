import 'dart:convert';
import 'dart:io';

import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/para.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ortak golden test vektörleri (test/golden/*.json). Aynı dosyalar ileride
/// sunucu hesap çekirdeğinde de çalıştırılacak. Değerler TEMSİLİDİR.
void main() {
  final g = jsonDecode(File('test/golden/teklif_v1.json').readAsStringSync()) as Map<String, dynamic>;
  final kalem = Kalem.fromJson(g['kalem'] as Map<String, dynamic>)!;
  final a = FiyatAyarlari();

  for (final v in (g['vakalar'] as List).cast<Map<String, dynamic>>()) {
    test('Golden teklif: ${v['ad']}', () {
      final s = teklifHesapla([kalem], a, TeklifEkleri.fromJson(v['ekler'] as Map<String, dynamic>));
      final b = v['beklenen'] as Map<String, dynamic>;
      expect(s.kalemToplami, b['kalemToplami']);
      expect(s.iskonto, b['iskonto']);
      expect(s.nakliye, b['nakliye']);
      expect(s.ekMaliyet, b['ekMaliyet']);
      expect(s.araToplam, b['araToplam']);
      expect(s.kdv, b['kdv']);
      expect(s.toplam, b['toplam']);
    });
  }

  test('Boş teklifte nakliye, ek maliyet ve iskonto yok', () {
    final s = teklifHesapla([], a, const TeklifEkleri(iskontoPct: 10, ekMaliyetKurus: 5000));
    expect(s.toplam, 0);
  });

  test('Ekler JSON gidiş-dönüş', () {
    const e = TeklifEkleri(iskontoPct: 7.5, iskontoKurus: 1, ekMaliyetKurus: -200, ekMaliyetAciklama: 'x');
    final d = TeklifEkleri.fromJson(jsonDecode(jsonEncode(e.toJson())) as Map<String, dynamic>);
    expect(d.toJson(), e.toJson());
  });

  group('Kuruş-kesin para', () {
    test('yarım yukarı yuvarlama', () {
      expect(yuzdeKurus(1, 50), 1); // 0,5 → 1
      expect(yuzdeKurus(3, 50), 2); // 1,5 → 2
      expect(yuzdeKurus(-3, 50), -2); // sıfırdan uzağa
      expect(yuzdeKurus(98682 * 5 + 3, 20), 98683); // 98682,6
      expect(yuzdeKurus(100, 8.25), 8); // 8,25 → 8
      expect(yuzdeKurus(1000, 0.05), 1); // 0,5 → 1
    });

    test('kayan nokta hatası yok', () {
      // double ile 3000 × 4.35 / 100 = 130.49999999999997 → 130 olurdu; doğrusu 130,5 → 131.
      expect((3000 * 4.35 / 100).round(), 130);
      expect(yuzdeKurus(3000, 4.35), 131);
      expect(yuzdeKurus(3000, 16.65), 500);
    });

    test('Decimal çarpım: kayan nokta gürültüsü yok, yarım yukarı', () {
      // double: 5.4 metre bazen 5.3999999999999995 olur; Decimal 5.4 kabul eder.
      expect(kurusCarp([0.1 + 0.2, 1000]), 300); // 0.30000000000000004 × 1000
      expect(kurusCarp([1.8, 90000, 1.1]), 178200);
      expect(kurusCarp([3000, 4.35, 0.01]), 131); // 130,5 → 131 (double: 130)
      expect(kurusCarp([2.5]), 3);
      expect(kurusCarp([-2.5]), -3);
      expect(kurusCarp([1.5, 1200, 1500]), 2700000);
    });

    test('tutar okuma', () {
      expect(tutarOku('1.500,50'), 150050);
      expect(tutarOku('1500.5'), 150050);
      expect(tutarOku('1500'), 150000);
      expect(tutarOku(' '), 0);
      expect(tutarOku('-25,5'), -2550);
      expect(tutarOku('12,345'), isNull);
      expect(tutarOku('abc'), isNull);
    });

    test('yüzde okuma', () {
      expect(yuzdeOku('8,25'), 8.25);
      expect(yuzdeOku(''), 0);
      expect(yuzdeOku('101'), isNull);
      expect(yuzdeOku('-1'), isNull);
    });
  });
}
