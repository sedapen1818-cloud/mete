import 'dart:math';

import 'package:aluvizyon/domain/el_cizimi.dart';
import 'package:flutter_test/flutter_test.dart';

const adlar = ['Açılır (sol menteşe)', 'Açılır (sağ menteşe)', 'Sabit', 'Çift açılım (sol)', 'Çift açılım (sağ)', 'Vasistas', 'Sürme'];

/// Köşeleri verilen çizgiyi titrek elle çizilmiş gibi üretir.
Cizgi el(List<(double, double)> k, {int tohum = 1, double titreme = 4}) {
  final r = Random(tohum);
  double t() => (r.nextDouble() - 0.5) * 2 * titreme;
  return [
    for (var i = 0; i + 1 < k.length; i++)
      for (var j = 0; j <= 20; j++) Point(k[i].$1 + (k[i + 1].$1 - k[i].$1) * j / 20 + t(), k[i].$2 + (k[i + 1].$2 - k[i].$2) * j / 20 + t()),
  ];
}

(Cerceve, CizimYorumu)? bul(List<Cizgi> c, {bool formVar = true}) => cerceveBul(c, en: 1500, boy: 1200, kanatAdlari: adlar, formVar: formVar);

const r = Rectangle<double>(50, 50, 300, 240);
CizimYorumu ekle(Taslak t, Cizgi c, {List<Cizgi> bekleyen = const []}) => cizgiEkle(t, r, c, en: 1500, boy: 1200, kanatAdlari: adlar, bekleyen: bekleyen);

void main() {
  test('Tek hamlede çizilen eğri dikdörtgen düz çerçeve olur (farklı el titremeleri)', () {
    for (var i = 0; i < 200; i++) {
      final b = bul([el([(52, 55), (345, 48), (352, 292), (47, 286), (50, 62)], tohum: i)]);
      expect(b, isNotNull, reason: 'tohum $i');
      final (c, y) = b!;
      expect(c.left, closeTo(50, 8));
      expect(c.right, closeTo(349, 8));
      expect(c.top, closeTo(51, 8));
      expect(c.bottom, closeTo(289, 8));
      expect(y.taslak.kirikKose, 0);
      expect(y.taslak.sagOran, isNull);
      expect(y.taslak.dikey.adet + y.taslak.yatay.adet, 0);
    }
  });

  test('Dört ayrı çizgi: çerçeve ancak dördüncü kenarda tamamlanır', () {
    final k = [el([(50, 50), (50, 290)]), el([(350, 45), (350, 295)]), el([(45, 290), (355, 290)]), el([(45, 50), (355, 52)])];
    for (var n = 1; n < 4; n++) {
      expect(bul(k.sublist(0, n)), isNull);
    }
    expect(bul(k), isNotNull);
    // Üst kenar yerine ortaya çizilen kayıt çerçeveyi tamamlamaz.
    expect(bul([...k.sublist(0, 3), el([(50, 170), (350, 170)])]), isNull);
  });

  test('Eğimli üst ve kırık köşeler tanınır', () {
    final egimli = bul([el([(50, 150), (350, 50), (350, 290), (50, 290), (50, 152)])])!.$2.taslak;
    expect(egimli.sagOran, closeTo(240 / 140, 0.15));
    expect(egimli.kirikKose, 0);
    final sol = bul([el([(50, 130), (130, 50), (350, 50), (350, 290), (50, 290), (50, 132)])])!.$2.taslak;
    expect(sol.kirikKose, 1);
    expect(sol.kirikEnOran, closeTo(80 / 300, 0.06));
    expect(sol.kirikBoyOran, closeTo(80 / 240, 0.06));
    final sag = bul([el([(50, 50), (270, 50), (350, 130), (350, 290), (50, 290), (50, 52)])])!.$2.taslak;
    expect(sag.kirikKose, 2);
    final iki = bul([el([(50, 130), (120, 50), (280, 50), (350, 130), (350, 290), (50, 290), (50, 132)])])!.$2.taslak;
    expect(iki.kirikKose, 3);
    final duz = bul([el([(50, 150), (350, 50), (350, 290), (50, 290), (50, 152)])], formVar: false)!.$2;
    expect(duz.taslak.sagOran, isNull);
    expect(duz.uyari, isNotNull);
  });

  test('Çerçeve ve içi birlikte çizilirse kayıt ve kanat da okunur', () {
    final (_, y) = bul([
      el([(200, 52), (202, 288)]),
      el([(190, 60), (60, 170), (190, 280)]),
      el([(50, 50), (350, 50), (350, 290), (50, 290), (50, 55)]),
    ])!;
    expect(y.taslak.dikey.adet, 1);
    expect(y.taslak.kanatlar(1500, 1200), {0: 'Açılır (sol menteşe)'});
  });

  test('Yaklaşık ortadaki kayıtlar eşit aralığa oturur, ölçü alanı boş kalır', () {
    var t = ekle(Taslak(), el([(148, 52), (152, 288)])).taslak;
    t = ekle(t, el([(252, 52), (249, 288)])).taslak;
    expect(t.dikey.konumlar(1500), [500, 1000]);
    expect(t.dikey.olculer(1500), isEmpty);
    // Aynı çizginin üstünden geçmek ikinci kayıt eklemez.
    expect(ekle(t, el([(151, 52), (149, 288)])).taslak.dikey.adet, 2);
  });

  test('Ortalı olmayan kayıtlar 10 mm’ye yuvarlanır ve simetrik düzelir', () {
    var t = ekle(Taslak(), el([(95, 52), (95, 288)])).taslak;
    t = ekle(t, el([(309, 52), (309, 288)])).taslak;
    final k = t.dikey.konumlar(1500);
    expect(k.every((v) => v % 10 == 0), isTrue);
    expect(k[0] + k[1], 1500);
    expect(t.dikey.olculer(1500), k);
  });

  test('Dayanacağı kayıt olmayan yarım çizgi kasaya uzatılır ve usta uyarılır', () {
    final y = ekle(Taslak(), el([(52, 170), (190, 170)]));
    expect(y.taslak.yatay.adet, 1);
    expect(y.uyari, contains('uzatıldı'));
  });

  test('Kanat işaretleri: sol, sağ, vasistas, sürme, çift açılım', () {
    String? tip(Cizgi c) => ekle(Taslak(), c).taslak.kanatYerleri.singleOrNull?.ad;
    for (var i = 0; i < 50; i++) {
      expect(tip(el([(340, 60), (60, 170), (340, 280)], tohum: i)), 'Açılır (sol menteşe)');
      expect(tip(el([(60, 60), (340, 170), (60, 280)], tohum: i)), 'Açılır (sağ menteşe)');
      expect(tip(el([(60, 280), (200, 60), (340, 280)], tohum: i)), 'Vasistas');
      expect(tip(el([(60, 280), (200, 60), (340, 280), (62, 280)], tohum: i)), 'Vasistas');
      expect(tip(el([(120, 170), (280, 170)], tohum: i)), 'Sürme');
      expect(tip(el([(120, 170), (280, 170), (255, 150)], tohum: i, titreme: 2)), 'Sürme');
    }
    final t = ekle(Taslak(), el([(60, 60), (340, 170), (60, 280)])).taslak;
    expect(ekle(t, el([(60, 280), (200, 60), (340, 280)])).taslak.kanatYerleri.single.ad, 'Çift açılım (sağ)');
  });

  test('İki ayrı çizgiyle çizilen üçgen birleşir', () {
    final a = el([(340, 60), (62, 170)]), b = el([(60, 172), (340, 280)]);
    final ilk = ekle(Taslak(), a);
    // Yatığa yakın tek çizgi kayıt sanılmaz, diğer yarısı beklenir.
    expect(ilk.anlasildi, isFalse);
    final son = ekle(ilk.taslak, b, bekleyen: [a]);
    expect(son.taslak.kanatYerleri.single.ad, 'Açılır (sol menteşe)');
    expect(son.taslak.dikey.adet + son.taslak.yatay.adet, 0);
  });

  test('Sol ve sağ menteşe aynı pozda birlikte olur', () {
    var t = Taslak(dikey: Eksen.esit(1));
    t = ekle(t, el([(190, 60), (60, 170), (190, 280)])).taslak;
    final y = ekle(t, el([(210, 60), (340, 170), (210, 280)]));
    expect(y.taslak.kanatlar(1500, 1200), {0: 'Açılır (sol menteşe)', 1: 'Açılır (sağ menteşe)'});
    expect(y.uyari, isNull);
  });

  test('Bölmeye çizilen dikdörtgen kanat yeri olur, kayıt olmaz', () {
    final y = ekle(Taslak(dikey: Eksen.esit(1)), el([(215, 65), (335, 65), (335, 275), (215, 275), (215, 68)], titreme: 2));
    expect(y.taslak.kanatlar(1500, 1200), {1: null});
    expect(y.taslak.dikey.adet, 1);
    expect(y.taslak.yatay.adet, 0);
  });

  test('Elle yazılan ölçü en değişse de aynı kalır; dışarı taşarsa geçersizdir', () {
    final e = Eksen.esit(1).tasi(0, 437, 1500);
    expect(e.konumlar(1500), [437]);
    expect(e.konumlar(1800), [437]);
    expect(e.olculer(1800), [437]);
    expect(e.gecerli(400), isFalse);
    expect(e.gecerli(1800), isTrue);
  });

  test('Yarım kayıt dayandığı kayıtta biter; bölge ve kanat ona göre bulunur', () {
    var t = ekle(Taslak(), el([(200, 52), (200, 288)])).taslak;
    final y = ekle(t, el([(204, 130), (346, 130)]));
    expect(y.uyari, isNull);
    t = y.taslak;
    expect(t.izgara.parcalar(false, 0), [1]);
    // Sol taraf tek bölge: üçgen boydan boya kanat olur.
    t = ekle(t, el([(190, 60), (60, 170), (190, 280)])).taslak;
    expect(t.kanatlar(1500, 1200), {0: 'Açılır (sol menteşe)'});
    expect(t.bolme(0, 1500, 1200), const Rectangle(0.0, 0.0, 0.5, 1.0));
    // Sağ alta ikinci yarım dikey: 750–1500 arasının tam ortası.
    t = ekle(t, el([(277, 135), (277, 286)])).taslak;
    expect(t.dikey.konumlar(1500), [750, 1125]);
    expect(t.izgara.parcalar(true, 1), [1]);
    // Yatay kaydın üstündeki bölge ikiye bölünmedi.
    expect(t.bolme(1, 1500, 1200).width, 0.5);
    // Dayanak dikey silinince yatay kayıt kasaya kadar uzar.
    expect(t.kayitSil(true, 0).izgara.parcalar(false, 0), [0, 1]);
  });

  test('Hepsi birlikte çizilirse yarım kayıt sıradan bağımsız okunur', () {
    final (_, y) = bul([
      el([(204, 130), (346, 130)]),
      el([(200, 52), (200, 288)]),
      el([(50, 50), (350, 50), (350, 290), (50, 290), (50, 55)]),
    ])!;
    expect(y.taslak.izgara.parcalar(false, 0), [1]);
  });
}
