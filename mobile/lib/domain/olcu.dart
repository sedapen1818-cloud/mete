/// Pilot ürün aileleri.
enum UrunAilesi {
  pvcPencere('PVC pencere'),
  kupeste('Küpeşte / Fransız balkon');

  const UrunAilesi(this.etiket);
  final String etiket;
}

/// Sahada alınan tek bir ölçü kaydı (mm cinsinden).
class OlcuKaydi {
  OlcuKaydi({
    required this.id,
    required this.etiket,
    required this.aile,
    required this.genislikMm,
    required this.yukseklikMm,
    required this.adet,
  });

  final String id;
  final String etiket;
  final UrunAilesi aile;
  final int genislikMm;
  final int yukseklikMm;
  final int adet;

  Map<String, Object> toJson() => {
        'id': id,
        'etiket': etiket,
        'aile': aile.name,
        'genislikMm': genislikMm,
        'yukseklikMm': yukseklikMm,
        'adet': adet,
      };

  factory OlcuKaydi.fromJson(Map<String, dynamic> j) => OlcuKaydi(
        id: j['id'] as String,
        etiket: j['etiket'] as String,
        aile: UrunAilesi.values.byName(j['aile'] as String),
        genislikMm: j['genislikMm'] as int,
        yukseklikMm: j['yukseklikMm'] as int,
        adet: j['adet'] as int,
      );
}

/// Ölçü doğrulama; hata yoksa null döner.
String? olcuHatasi(int? genislikMm, int? yukseklikMm, int? adet) {
  if (genislikMm == null || genislikMm < 200 || genislikMm > 6000) {
    return 'Genişlik 200–6000 mm arasında olmalı';
  }
  if (yukseklikMm == null || yukseklikMm < 200 || yukseklikMm > 3500) {
    return 'Yükseklik 200–3500 mm arasında olmalı';
  }
  if (adet == null || adet < 1 || adet > 999) {
    return 'Adet 1–999 arasında olmalı';
  }
  return null;
}
