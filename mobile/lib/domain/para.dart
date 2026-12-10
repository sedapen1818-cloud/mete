/// Kuruş-kesin para yardımcıları (docs/domain/calculation-spec.md).
///
/// Tutarlar tam sayı kuruş (1/100 para birimi). Yüzdeler en fazla 2 ondalık
/// (ör. %8,25) kabul edilir ve baz puana (1/10000) çevrilir; çarpım tam sayıyla
/// yapılır, sonuç kuruşa "yarım yukarı" (sıfırdan uzağa) yuvarlanır. Böylece
/// kayan nokta hatası tutara karışmaz.
library;

import 'package:decimal/decimal.dart';

/// Yüzdeyi baz puana çevirir: 8.25 → 825.
int bazPuan(double yuzde) => (yuzde * 100).round();

/// [pay] / [payda] tam sayı bölmesini yarım yukarı (sıfırdan uzağa) yuvarlar.
int bolYuvarla(int pay, int payda) {
  assert(payda > 0);
  final neg = pay < 0;
  final m = pay.abs();
  final q = m ~/ payda, r = m % payda;
  final s = (r * 2 >= payda) ? q + 1 : q;
  return neg ? -s : s;
}

/// [kurus] tutarının yüzde [yuzde]'si, kuruşa yuvarlanmış.
int yuzdeKurus(int kurus, double yuzde) => bolYuvarla(kurus * bazPuan(yuzde), 10000);

/// Kullanıcının yazdığı tutarı kuruşa çevirir ("1.500,50", "1500.5", "1500").
/// Geçersizse null. Kayan nokta kullanılmaz.
int? tutarOku(String metin) {
  var t = metin.replaceAll(RegExp(r'\s'), '');
  if (t.isEmpty) return 0;
  if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
  final m = RegExp(r'^(-?)(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
  if (m == null) return null;
  final tam = int.parse(m.group(2)!);
  final kesir = int.parse((m.group(3) ?? '0').padRight(2, '0'));
  final k = tam * 100 + kesir;
  return m.group(1) == '-' ? -k : k;
}

/// Yüzde metnini okur ("8,25" → 8.25). Geçersiz veya 0–100 dışıysa null.
double? yuzdeOku(String metin) {
  final t = metin.trim().replaceAll(',', '.');
  if (t.isEmpty) return 0;
  final v = double.tryParse(t);
  if (v == null || v < 0 || v > 100) return null;
  return v;
}

final _yarim = Decimal.parse('0.5');

/// Bir `double` değeri Decimal'e çevirir. 12 anlamlı basamağa indirgeyerek
/// ikili kayan nokta gürültüsünü atar (ör. 5.3999999999999995 → 5.4).
/// Ölçüler mm'den, oranlar en fazla birkaç ondalıktan geldiği için bu güvenlidir.
Decimal dec(num x) {
  if (x is int) return Decimal.fromInt(x);
  final d = x.toDouble();
  if (!d.isFinite) throw ArgumentError.value(x, 'x', 'sonlu sayı olmalı');
  return Decimal.parse(Decimal.parse(d.toStringAsPrecision(12)).toString());
}

/// Çarpanları Decimal ile tam çarpar ve sonucu kuruşa yarım yukarı
/// (sıfırdan uzağa) yuvarlar. Miktar × birim fiyat × katsayı hesapları için.
int kurusCarp(List<num> carpanlar) {
  var d = Decimal.one;
  for (final c in carpanlar) {
    d = d * dec(c);
  }
  final m = (d.abs() + _yarim).floor().toBigInt().toInt();
  return d < Decimal.zero ? -m : m;
}
