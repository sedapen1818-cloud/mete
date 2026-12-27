/// Abonelik kuralları. Ekran ve ağ bilmez.
enum AbonelikDurumu {
  bekliyor('Onay bekliyor'),
  deneme('Ücretsiz deneme'),
  aktif('Aktif'),
  bitti('Süresi doldu'),
  iptal('İptal edildi'),
  iade('İade edildi');

  const AbonelikDurumu(this.ad);
  final String ad;

  /// Tanınmayan durum kapalı sayılır.
  static AbonelikDurumu oku(Object? ham) =>
      values.firstWhere((d) => d.name == ham, orElse: () => AbonelikDurumu.bekliyor);
}

/// Sunucunun verdiği son cevap ve alındığı an (cihaz saati).
class AbonelikBilgisi {
  const AbonelikBilgisi({required this.durum, required this.acik, required this.yonetici, required this.kontrol, this.bitis, this.denemeRed = false, this.telefonGerekli = false});

  final AbonelikDurumu durum;
  /// Sunucunun kararı. İptal edilen abonelik dönem sonuna kadar açıktır.
  final bool acik;
  final bool yonetici;

  /// Bu cihaz ya da e-posta ücretsiz denemeyi daha önce kullanmış.
  final bool denemeRed;

  /// Ücretsiz deneme için önce SMS koduyla telefon doğrulanmalı.
  final bool telefonGerekli;
  final DateTime? bitis;
  final DateTime kontrol;

  /// İnternetsiz şantiyede çalışma payı. İade, cihaz internete
  /// çıkmasa bile en geç bu süre sonunda uygulamayı kapatır.
  static const cevrimdisiSure = Duration(days: 3);
  static const _saatPayi = Duration(minutes: 10);

  /// Sunucuya ulaşılamadığında son cevaba ne kadar güvenileceği. Cihaz saati
  /// geri alınmışsa güvenilmez.
  bool cevrimdisiAcik(DateTime simdi) {
    if (!acik || simdi.isBefore(kontrol.subtract(_saatPayi))) return false;
    if (simdi.difference(kontrol) > cevrimdisiSure) return false;
    return yonetici || (bitis != null && simdi.isBefore(bitis!));
  }

  Map<String, dynamic> toJson() => {
        'durum': durum.name,
        'acik': acik,
        'yonetici': yonetici,
        'deneme_red': denemeRed,
        'telefon_gerekli': telefonGerekli,
        'bitis': bitis?.toUtc().toIso8601String(),
        'kontrol': kontrol.toUtc().toIso8601String(),
      };

  factory AbonelikBilgisi.fromJson(Map<String, dynamic> j, {DateTime? kontrol}) => AbonelikBilgisi(
        durum: AbonelikDurumu.oku(j['durum']),
        acik: j['acik'] == true,
        yonetici: j['yonetici'] == true,
        denemeRed: j['deneme_red'] == true,
        telefonGerekli: j['telefon_gerekli'] == true,
        bitis: DateTime.tryParse('${j['bitis']}'),
        kontrol: kontrol ?? DateTime.parse(j['kontrol'] as String),
      );
}

/// Yöneticinin gördüğü abone satırı.
class Abone {
  const Abone({required this.id, required this.eposta, required this.ad, required this.durum, this.bitis, this.ayniIp = 0});
  final String id;
  final String eposta;
  final String ad;
  final AbonelikDurumu durum;
  final DateTime? bitis;

  /// Son 30 günde aynı internetten başlatılan başka deneme sayısı.
  final int ayniIp;

  /// Bitiş gününe kadar açık olan durumlar.
  static const surer = {AbonelikDurumu.deneme, AbonelikDurumu.aktif, AbonelikDurumu.iptal};

  factory Abone.fromJson(Map<String, dynamic> j, DateTime simdi) {
    final bitis = DateTime.tryParse('${j['bitis']}');
    var durum = AbonelikDurumu.oku(j['durum']);
    if (surer.contains(durum) && (bitis == null || !bitis.isAfter(simdi))) durum = AbonelikDurumu.bitti;
    return Abone(
      id: j['kullanici_id'] as String,
      eposta: j['eposta'] as String? ?? '',
      ad: j['ad'] as String? ?? '',
      durum: durum,
      bitis: bitis,
      ayniIp: j['ayni_ip'] as int? ?? 0,
    );
  }
}

/// Cep numarasını uluslararası biçime çevirir: "0555 000 00 00" → "+905550000000".
/// Ülke kodsuz numara Türkiye sayılır. Geçersizse null.
String? telefonOku(String metin) {
  var t = metin.replaceAll(RegExp(r'[\s()\-.]'), '');
  if (t.startsWith('00')) t = '+${t.substring(2)}';
  if (!t.startsWith('+')) t = '+90${t.replaceFirst(RegExp(r'^(90(?=5\d{9}$)|0)'), '')}';
  return RegExp(t.startsWith('+90') ? r'^\+905\d{9}$' : r'^\+[1-9]\d{7,14}$').hasMatch(t) ? t : null;
}

String tarihYaz(DateTime t) {
  final y = t.toLocal();
  return '${y.day.toString().padLeft(2, '0')}.${y.month.toString().padLeft(2, '0')}.${y.year}';
}

enum AboneIslemi {
  yil('1 yıl aç / uzat'),
  ay('1 ay aç / uzat'),
  iptal('İptal et, dönem sonunda kapansın'),
  iade('İade et, hemen kapat');

  const AboneIslemi(this.ad);
  final String ad;
  bool get odemeli => this == yil || this == ay;

  bool uygun(AbonelikDurumu d) => switch (this) {
        yil || ay => true,
        iptal => d == AbonelikDurumu.aktif,
        iade => d == AbonelikDurumu.aktif || d == AbonelikDurumu.iptal,
      };
}
