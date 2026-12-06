import 'dart:convert';

import 'katalog.dart';

/// Fiyat birimi: metrekare veya metretül.
enum Birim {
  m2('m²'),
  mtul('mtül');

  const Birim(this.etiket);
  final String etiket;
}

/// Para birimi (sembol, ondalık ayırıcı, binlik ayırıcı, sembol önde mi).
enum ParaBirimi {
  tryTl('TRY', 'TL', ',', '.', false),
  eur('EUR', '€', ',', '.', false),
  usd('USD', r'$', '.', ',', true),
  gbp('GBP', '£', '.', ',', true),
  gel('GEL', '₾', ',', ' ', false),
  azn('AZN', '₼', ',', ' ', false),
  iqd('IQD', 'IQD', '.', ',', false),
  rub('RUB', '₽', ',', ' ', false);

  const ParaBirimi(this.kod, this.sembol, this.ondalik, this.binlik, this.onde);
  final String kod;
  final String sembol;
  final String ondalik;
  final String binlik;
  final bool onde;
}

/// Bir ürünün panelden girilen birim fiyatı (kuruş, KDV hariç).
class UrunFiyati {
  const UrunFiyati(this.birim, this.kurus);
  final Birim birim;
  final int kurus;

  Map<String, Object> toJson() => {'birim': birim.name, 'kurus': kurus};
}

/// Varsayılan birim fiyatlar: ÖRNEK DEĞERLER, usta panelden değiştirir.
final Map<String, UrunFiyati> varsayilanUrunFiyatlari = {
  'pencere': const UrunFiyati(Birim.m2, 350000),
  'kapi': const UrunFiyati(Birim.m2, 550000),
  'cam_balkon': const UrunFiyati(Birim.mtul, 450000),
  'surme_balkon': const UrunFiyati(Birim.mtul, 450000),
  'giyotin': const UrunFiyati(Birim.m2, 900000),
  'kupeste': const UrunFiyati(Birim.mtul, 280000),
  'kepenk': const UrunFiyati(Birim.m2, 250000),
  'otomatik_gecis': const UrunFiyati(Birim.m2, 450000),
  'seksiyonel': const UrunFiyati(Birim.m2, 400000),
  'kompozit': const UrunFiyati(Birim.m2, 180000),
  'kis_bahcesi': const UrunFiyati(Birim.m2, 600000),
  'zip_perde': const UrunFiyati(Birim.m2, 220000),
  'tavan_zip': const UrunFiyati(Birim.m2, 320000),
  'sineklik': const UrunFiyati(Birim.m2, 90000),
  'ruzgar_kirici': const UrunFiyati(Birim.mtul, 650000),
};

/// Ustanın panelden değiştirdiği fiyatlar ve oranlar.
/// Panelden değiştirilebilen sabit fiyatlar (kuruş) ve etiketleri.
const sabitEtiketleri = {
  'kapi_tek': 'Kış bahçesi kapısı: tek kanat (adet)',
  'kapi_cift': 'Kış bahçesi kapısı: çift kanat (adet)',
  'kapi_oto_kayar': 'Otomatik kayar kapı, fotoselli (adet)',
  'kapi_oto_carpma': 'Otomatik çarpma kapı (adet)',
  'kutu_profil_m': 'Kutu profil (metre)',
};
const varsayilanSabitler = {'kapi_tek': 900000, 'kapi_cift': 1600000, 'kapi_oto_kayar': 2800000, 'kapi_oto_carpma': 2200000, 'kutu_profil_m': 30000};

class FiyatAyarlari {
  FiyatAyarlari({
    this.firmaAdi = 'Firma Adı',
    this.firmaTelefon = '',
    this.paraBirimi = ParaBirimi.tryTl,
    Map<String, UrunFiyati>? urunFiyatlari,
    this.pvcMtul = 25000,
    this.aluKg = 30000,
    this.aluKgM = 1.1,
    this.camM2 = 90000,
    this.camFirePct = 10,
    this.kumandaFiyat = 75000,
    this.aksesuarAdet = 65000,
    this.iscilikM2 = 40000,
    this.montajAdet = 30000,
    this.nakliye = 25000,
    this.firePct = 8,
    this.karPct = 25,
    this.kdvPct = 20,
    this.teklifGecerlilikGun = 15,
    this.katsayilar = const {},
    Map<String, int>? sabitler,
  })  : urunFiyatlari = {...varsayilanUrunFiyatlari, ...?urunFiyatlari},
        sabitler = {...varsayilanSabitler, ...?sabitler};

  /// Seçenek katsayısı değişiklikleri: 'ürünId|grup|seçenek' → katsayı.
  final Map<String, double> katsayilar;
  final Map<String, int> sabitler;
  int sabit(String k) => sabitler[k] ?? varsayilanSabitler[k] ?? 0;

  final String firmaAdi;
  final String firmaTelefon;
  final ParaBirimi paraBirimi;
  final Map<String, UrunFiyati> urunFiyatlari;
  /// PVC ortak metretül fiyatı (doğrama: kasa + kanat + kayıt metresi).
  final int pvcMtul;

  /// Alüminyum ortak kilo fiyatı.
  final int aluKg;

  /// VARSAYIM: ortalama profil ağırlığı kg/m (seri kataloğundan gelecek).
  final double aluKgM;
  final int camM2;

  /// Cam kesim firesi (%), cam maliyetine eklenir.
  final double camFirePct;
  /// Kumandalı seçimlerde adet başı eklenen kumanda fiyatı.
  final int kumandaFiyat;
  final int aksesuarAdet;
  final int iscilikM2;
  final int montajAdet;
  final int nakliye;
  final double firePct;
  final double karPct;
  final double kdvPct;
  final int teklifGecerlilikGun;

  UrunFiyati fiyat(Urun u) => urunFiyatlari[u.id] ?? const UrunFiyati(Birim.m2, 0);

  FiyatAyarlari kopya({
    String? firmaAdi,
    String? firmaTelefon,
    ParaBirimi? paraBirimi,
    Map<String, UrunFiyati>? urunFiyatlari,
    int? pvcMtul,
    int? aluKg,
    double? aluKgM,
    int? camM2,
    double? camFirePct,
    int? kumandaFiyat,
    int? aksesuarAdet,
    int? iscilikM2,
    int? montajAdet,
    int? nakliye,
    double? firePct,
    double? karPct,
    double? kdvPct,
    int? teklifGecerlilikGun,
    Map<String, double>? katsayilar,
    Map<String, int>? sabitler,
  }) =>
      FiyatAyarlari(
        firmaAdi: firmaAdi ?? this.firmaAdi,
        firmaTelefon: firmaTelefon ?? this.firmaTelefon,
        paraBirimi: paraBirimi ?? this.paraBirimi,
        urunFiyatlari: urunFiyatlari ?? this.urunFiyatlari,
        pvcMtul: pvcMtul ?? this.pvcMtul,
        aluKg: aluKg ?? this.aluKg,
        aluKgM: aluKgM ?? this.aluKgM,
        camM2: camM2 ?? this.camM2,
        camFirePct: camFirePct ?? this.camFirePct,
        kumandaFiyat: kumandaFiyat ?? this.kumandaFiyat,
        aksesuarAdet: aksesuarAdet ?? this.aksesuarAdet,
        iscilikM2: iscilikM2 ?? this.iscilikM2,
        montajAdet: montajAdet ?? this.montajAdet,
        nakliye: nakliye ?? this.nakliye,
        firePct: firePct ?? this.firePct,
        karPct: karPct ?? this.karPct,
        kdvPct: kdvPct ?? this.kdvPct,
        teklifGecerlilikGun: teklifGecerlilikGun ?? this.teklifGecerlilikGun,
        katsayilar: katsayilar ?? this.katsayilar,
        sabitler: sabitler ?? this.sabitler,
      );

  Map<String, Object> toJson() => {
        'firmaAdi': firmaAdi,
        'firmaTelefon': firmaTelefon,
        'paraBirimi': paraBirimi.kod,
        'urunFiyatlari': urunFiyatlari.map((k, v) => MapEntry(k, v.toJson())),
        'pvcMtul': pvcMtul,
        'aluKg': aluKg,
        'aluKgM': aluKgM,
        'camM2': camM2,
        'camFirePct': camFirePct,
        'kumandaFiyat': kumandaFiyat,
        'aksesuarAdet': aksesuarAdet,
        'iscilikM2': iscilikM2,
        'montajAdet': montajAdet,
        'nakliye': nakliye,
        'firePct': firePct,
        'karPct': karPct,
        'kdvPct': kdvPct,
        'teklifGecerlilikGun': teklifGecerlilikGun,
        'katsayilar': katsayilar,
        'sabitler': sabitler,
      };

  /// Bozuk/eksik veride varsayılana döner; negatif değerleri kabul etmez.
  factory FiyatAyarlari.fromJson(Map<String, dynamic> j) {
    final d = FiyatAyarlari();
    int i(Object? x, int v) => x is num && x >= 0 && x < 1e12 ? x.round() : v;
    double p(String k, double v) {
      final x = j[k];
      return x is num && x >= 0 && x <= 100 ? x.toDouble() : v;
    }

    String s(String k, String v) => j[k] is String ? (j[k] as String) : v;
    final uf = <String, UrunFiyati>{};
    final ham = j['urunFiyatlari'];
    if (ham is Map) {
      ham.forEach((k, v) {
        if (k is String && v is Map && varsayilanUrunFiyatlari.containsKey(k)) {
          final b = Birim.values.where((e) => e.name == v['birim']).firstOrNull;
          if (b != null) uf[k] = UrunFiyati(b, i(v['kurus'], 0));
        }
      });
    }
    return FiyatAyarlari(
      firmaAdi: s('firmaAdi', d.firmaAdi),
      firmaTelefon: s('firmaTelefon', d.firmaTelefon),
      paraBirimi: ParaBirimi.values.where((e) => e.kod == j['paraBirimi']).firstOrNull ?? d.paraBirimi,
      urunFiyatlari: uf,
      pvcMtul: i(j['pvcMtul'], d.pvcMtul),
      aluKg: i(j['aluKg'], d.aluKg),
      aluKgM: j['aluKgM'] is num && (j['aluKgM'] as num) > 0 && (j['aluKgM'] as num) < 20 ? (j['aluKgM'] as num).toDouble() : d.aluKgM,
      camM2: i(j['camM2'], d.camM2),
      camFirePct: p('camFirePct', d.camFirePct),
      kumandaFiyat: i(j['kumandaFiyat'], d.kumandaFiyat),
      aksesuarAdet: i(j['aksesuarAdet'], d.aksesuarAdet),
      iscilikM2: i(j['iscilikM2'], d.iscilikM2),
      montajAdet: i(j['montajAdet'], d.montajAdet),
      nakliye: i(j['nakliye'], d.nakliye),
      firePct: p('firePct', d.firePct),
      karPct: p('karPct', d.karPct),
      kdvPct: p('kdvPct', d.kdvPct),
      teklifGecerlilikGun: i(j['teklifGecerlilikGun'], d.teklifGecerlilikGun),
      katsayilar: {
        if (j['katsayilar'] is Map)
          for (final e in (j['katsayilar'] as Map).entries)
            if (e.key is String && e.value is num && (e.value as num) > 0 && (e.value as num) < 20) e.key as String: (e.value as num).toDouble(),
      },
      sabitler: {
        if (j['sabitler'] is Map)
          for (final e in (j['sabitler'] as Map).entries)
            if (e.key is String && varsayilanSabitler.containsKey(e.key)) e.key as String: i(e.value, varsayilanSabitler[e.key]!),
      },
    );
  }

  String encode() => jsonEncode(toJson());
  static FiyatAyarlari decode(String? s) {
    if (s == null) return FiyatAyarlari();
    try {
      return FiyatAyarlari.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return FiyatAyarlari();
    }
  }
}
