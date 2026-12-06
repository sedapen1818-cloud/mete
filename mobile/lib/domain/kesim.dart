import 'dart:math';

/// Ustanın Excel kesim programlarından birebir aktarılan sistem hesapları.
/// Tüm ölçüler mm. Formüller ve kg/m değerleri Excel dosyalarındaki gibidir.

class KesimSatiri {
  const KesimSatiri(this.kod, this.ad, this.olcu, this.adet, this.kgM);
  final String kod;
  final String ad;

  /// Kesim ölçüsü (mm).
  final double olcu;
  final int adet;

  /// Metre ağırlığı (kg/m).
  final double kgM;
  double get kg => olcu / 1000 * kgM * adet;
}

class CamOlcusu {
  const CamOlcusu(this.ad, this.en, this.boy, this.adet);
  final String ad;
  final double en;
  final double boy;
  final int adet;
  double get m2 => en * boy / 1000000 * adet;
}

class KesimSonucu {
  const KesimSonucu(this.sistem, this.profiller, this.cam);
  final String sistem;
  final List<KesimSatiri> profiller;
  final CamOlcusu cam;
  double get toplamKg => profiller.fold(0.0, (s, p) => s + p.kg);
}

KesimSatiri _k(String kod, String ad, double olcu, int adet, double kgM) => KesimSatiri(kod, ad, olcu, adet, kgM);

/// LOTUS giyotin, 22 mm ısıcam (4/14/4). W genişlik, H yükseklik, n sistem adedi.
KesimSonucu lotusGiyotin22(double w, double h, [int n = 1]) {
  final orta = (h - 161) / 3 - 53;
  final ray = h - 170;
  final cerceve = w - 213;
  return KesimSonucu('Lotus giyotin 22 mm', [
    _k('37272', 'Motor kutusu (dış)', w - 12, n, 2.7),
    _k('37271', 'Motor kutusu (iç)', w - 13, n, 0.847),
    _k('5312', 'Motor borusu', w - 93, n, 1.1),
    _k('3064', 'Orta kanat yan dikme', orta, n * 4, 1.03),
    _k('3066', 'Alt baza', w - 43, n, 1.4),
    _k('3067', 'Alt üst çerçeve', cerceve, n * 2, 0.8),
    _k('3068', 'Çekici', cerceve, n * 4, 0.86),
    _k('3569', 'Sabit kanat yan dikme', orta, n * 2, 1.2),
    _k('3070', 'Üst çerçeve mafsal', w - 219, n, 0.69),
    _k('3071', 'Yan dikme rayı dış tırnak 1', ray, n * 2, 0.51),
    _k('3072', 'Yan dikme rayı dış tırnak 2', h - (orta + 79 + 140 + 15 + 4), n * 2, 1.17),
    _k('3073', 'Yan dikme rayı iç tırnak', ray + 15, n * 2, 0.54),
    _k('3570', 'Yan dikme rayı', ray, n * 2, 1.77),
  ], CamOlcusu('22 mm ısıcam (4/14/4)', orta + 34, cerceve + 34, n * 3));
}

/// Giyotin 24 mm, 3'lü sistem. Zincirli ve kayışlı aynı profilleri kullanır;
/// yalnızca kanat dikme düşümü (51/50) ve cam payı (41/40) farklıdır.
KesimSonucu giyotin24(double w, double h, {required bool zincirli, int n = 1}) {
  final ray = h - 155;
  final dikme = ray / 3 - (zincirli ? 51 : 50);
  return KesimSonucu(zincirli ? 'Giyotin 24 mm zincirli' : 'Giyotin 24 mm kayışlı', [
    _k('37272', 'Tüp motor dış kasa', w - 29, n, 2.645),
    _k('37271', 'Tüp motor iç kapak', w - 5, n, 0.847),
    _k('37267', "3'lü ray dış kasası", ray, n * 2, 1.624),
    _k('37268', "3'lü ray iç tırnak", ray - 1, n * 4, 0.464),
    _k('37269', "3'lü ray dış tırnak", h - 183, n * 2, 0.475),
    _k('37263', 'Kanat dikme', dikme, n * 6, 0.545),
    _k('37263', 'Kanat dikme (yatay)', w - 180, n, 0.545),
    _k('37264', 'Çekici', w - 180, n * 4, 0.825),
    _k('37265', 'Çerçeve kapak', w - 180, n, 1.285),
    _k('37266', 'Alt baza', w - 30, n, 1.483),
    _k('37270', 'Kapak profili', ray - (dikme + 74), n * 2, 0.23),
    _k('37115', 'Motor borusu', w - 48, n, 1.0),
  ], CamOlcusu(zincirli ? '24 mm ısıcam (4/16/4)' : '8 mm temperli', w - 180 + (zincirli ? 41 : 40), dikme + 30, n * 3));
}

/// Silinebilir giyotin, 24 mm temperli ısıcam. Excel'de ağırlık gr/m.
KesimSonucu silinebilirGiyotin(double w, double h, [int n = 1]) {
  final ray = h - 138;
  final cam = (ray - 63) / 3;
  return KesimSonucu('Silinebilir giyotin 24 mm', [
    _k('4527', 'Motor kutu', w - 10, n, 2.635),
    _k('5521', 'Motor kapak', w - 10, n, 0.885),
    _k('5986', 'Sağ sol ray', ray, n * 2, 2.013),
    _k('5985', 'Sağ sol ray orta', ray, n * 2, 1.237),
    _k('5981', 'Sağ sol ray kapak', ray - (cam + 46.5), n * 2, 0.546),
    _k('5982', 'Açılır kanat alt', w - 170, n, 0.85),
    _k('5401', 'Açılır kanat üst', w - 170, n, 0.91),
    _k('5983', 'Açılır kanat sağ-sol dikme', cam + 2, n * 2, 0.936),
    _k('5980', 'Açılır kanat tij', cam + 8, n * 2, 0.277),
    _k('5401', 'Tırnaklı kanat', w - 170, n * 3, 0.91),
    _k('5400', 'Kanat yan dikme', cam - 40, n * 4, 0.795),
    _k('5982', 'Üst baza kanat', w - 170, n, 0.85),
    _k('5984', 'Üst baza kapak hareketli', w - 170, n, 0.575),
    _k('5987', 'Alt etek baza', w - 20, n, 1.39),
    _k('5395', 'Ray kapak', ray - (cam + 2), n * 2, 0.17),
    _k('5395', 'Ray kapak (kısa)', cam + 10, n * 2, 0.17),
    _k('5522', 'Motor kapak fitil ve damlalık', w - 152, n, 0.33),
    _k('-', 'Motor borusu 70 8 gen', w - 20, n, 0),
  ], CamOlcusu('24 mm temperli ısıcam', w - 131, cam, n * 3));
}

/// Eşikli ısıcamlı sürme. ray: 3 veya 5 kanat.
KesimSonucu isicamliSurme(double w, double h, {required int ray, int n = 1}) {
  assert(ray == 3 || ray == 5);
  final bes = ray == 5;
  final camEn = (w - (bes ? 137.6 : 128.4)) / ray;
  final kol = h - 38 - 40;
  return KesimSonucu("$ray'lü ısıcamlı sürme", [
    _k(bes ? '6200+6202' : '6202', 'Alt - üst kasa', w - 17, n * 2, bes ? 2.185 : 1.305),
    _k(bes ? '6201+6203' : '6203', 'Sağ sol kasa', h, n * 2, bes ? 1.455 : 0.87),
    _k('6207', 'Kasa U profili', h - 22, n * 2, 0.17),
    _k('6205', 'Alt - üst baza', camEn + 4, ray * n * 2, 0.65),
    _k('6204', 'Kol profili', kol, n * 2, 0.89),
    _k('6206', 'Kenet profili', kol, n * (ray * 2 - 2), 0.455),
  ], CamOlcusu('Isıcam', camEn, h - 116, n * ray));
}

/// KNN112 110x145 kapaksız direk kış bahçesi. w cephe, l açılım, hDuvar arka duvar.
/// oval: oval oluk (arka üçgen = ön açılımın %10,51'i). Düz oluk Excel'inde arka
/// üçgen 402,92 mm sabit girilmiş; varsayılan bu, usta arkaUcgen ile değiştirebilir.
KesimSonucu knn112(double w, double l, double hDuvar, {required bool oval, double? arkaUcgen, int ayak = 3, int bolme = 6, int n = 1}) {
  final onAcilim = l - (oval ? 135.94 + 18.33 : 148 + 18.33);
  final ucgen = arkaUcgen ?? (oval ? onAcilim * 10.51 / 100 : 402.92);
  final lager = sqrt(onAcilim * onAcilim + ucgen * ucgen);
  final ayakH = hDuvar - (ucgen + 182.54) - 4;
  final kapak = lager + (oval ? 90 : 93);
  final onArka = ((w - 64) - 60 * bolme) / bolme;
  return KesimSonucu(oval ? 'KNN112 oval oluk' : 'KNN112 düz oluk', [
    _k('2532', 'Arka askı', w, n, 2.651),
    _k('2490', 'Cam kayıt eko', lager, (bolme + 1) * n, 1.721),
    _k('2535', 'Orta kapak', kapak, (bolme - 1) * n, 0.312),
    _k('2536', 'Yan kapak', kapak, n * 2, 0.415),
    _k('2534', 'Baskı', kapak, (bolme + 1) * n, 0.515),
    _k('2111', '110x145 ayak', ayakH - 51, ayak * n, 3.044),
    _k('2533', 'Ön ve arka kapak', onArka, bolme * 2 * n, 0.6),
    _k(oval ? '2594' : '2530', 'Su oluk', w, n, oval ? 4.7 : 5.399),
  ], CamOlcusu('16 mm polikarbon / 8 mm lamine', onArka + 34, kapak, bolme * n));
}

/// Kış bahçesi için Excel varsayılanı ile aynı ayak ve bölme sayısı.
int knnAyak(double w) => (w / 3000).ceil() + 1;
int knnBolme(double w) => ((w - 64) / 1000).ceil();
