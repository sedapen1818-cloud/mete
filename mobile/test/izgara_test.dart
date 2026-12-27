import 'dart:convert';
import 'dart:math';

import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/izgara.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bölgeler çakışmadan bütün bölmeleri kaplar (hepsi dikdörtgendir).
void denetle(Izgara g) {
  final sahip = List.filled(g.sutun * g.satir, -1);
  for (var i = 0; i < sahip.length; i++) {
    final (c0, r0, c1, r1) = g.bolge(i);
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        expect(g.bolge(r * g.sutun + c), (c0, r0, c1, r1), reason: '${g.eksikDikey} ${g.eksikYatay}');
      }
    }
  }
}

Kalem kalem({List<Eksik> eksikYatay = const [], Map<int, String> tipler = const {}}) => Kalem(
    id: '1', urun: pencere, etiket: 'P', enMm: 2000, boyMm: 1000, adet: 1, secimler: const {}, dikeyKayit: 1, yatayKayit: 1, eksikYatay: eksikYatay, kanatBolmeleri: const [0, 1], kanatTipleri: tipler);

void main() {
  test('Rastgele ekle / sil / parça sil: bölgeler hep dikdörtgen kalır', () {
    for (var tohum = 0; tohum < 400; tohum++) {
      final r = Random(tohum);
      var g = Izgara(0, 0);
      for (var adim = 0; adim < 12; adim++) {
        final d = r.nextBool(), n = d ? g.dikey : g.yatay, karsi = d ? g.satir : g.sutun;
        g = switch (r.nextInt(4)) {
          0 when n > 0 => g.sil(d, r.nextInt(n)),
          1 when n > 0 => g.parcaSil(d, r.nextInt(n), r.nextInt(karsi)),
          _ => g.ekle(d, r.nextInt(n + 1), {r.nextInt(karsi)}),
        };
        denetle(g);
      }
    }
  });

  test('Yarım kaydın yalnız gerçek boyu metretüle girer; tam kayıtta hesap aynı', () {
    expect(miktar(kalem(), Birim.mtul), closeTo(6 + 1 + 2, 1e-9));
    expect(miktar(kalem(eksikYatay: const [(0, 0)]), Birim.mtul), closeTo(6 + 1 + 1, 1e-9));
  });

  test('Karışık kanat tipi ve yarım kayıt saklanır, özette görünür, sol/sağ fiyatı değiştirmez', () {
    final k = kalem(eksikYatay: const [(0, 0)], tipler: const {1: 'Açılır (sağ menteşe)'});
    final y = Kalem.fromJson(jsonDecode(jsonEncode(k.toJson())) as Map<String, dynamic>)!;
    expect(y.kanatAdi(0), 'Açılır (sol menteşe)');
    expect(y.kanatAdi(1), 'Açılır (sağ menteşe)');
    expect(y.izgara.eksikYatay, {(0, 0)});
    expect(y.ozet, contains('Açılır (sol menteşe) + Açılır (sağ menteşe)'));
    final a = FiyatAyarlari();
    expect(kalemHesapla(y, a).netKurus, kalemHesapla(kalem(eksikYatay: const [(0, 0)]), a).netKurus);
  });
}
