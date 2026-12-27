/// Abonelik kuralları. Ekran ve ağ bilmez.
enum AbonelikDurumu {
  bekliyor('Onay bekliyor'),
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
  const AbonelikBilgisi({required this.durum, required this.yonetici, required this.kontrol, this.bitis});

  final AbonelikDurumu durum;
  final bool yonetici;
  final DateTime? bitis;
  final DateTime kontrol;

  /// İnternetsiz şantiyede çalışma payı. İptal ve iade, cihaz internete
  /// çıkmasa bile en geç bu süre sonunda uygulamayı kapatır.
  static const cevrimdisiSure = Duration(days: 3);
  static const _saatPayi = Duration(minutes: 10);

  /// Sunucu cevabı tazeyken geçerlidir: süreyi sunucu kendi saatiyle ölçer.
  bool get acik => yonetici || durum == AbonelikDurumu.aktif;

  /// Sunucuya ulaşılamadığında son cevaba ne kadar güvenileceği. Cihaz saati
  /// geri alınmışsa güvenilmez.
  bool cevrimdisiAcik(DateTime simdi) {
    if (!acik || simdi.isBefore(kontrol.subtract(_saatPayi))) return false;
    if (simdi.difference(kontrol) > cevrimdisiSure) return false;
    return yonetici || (bitis != null && simdi.isBefore(bitis!));
  }

  Map<String, dynamic> toJson() => {
        'durum': durum.name,
        'yonetici': yonetici,
        'bitis': bitis?.toUtc().toIso8601String(),
        'kontrol': kontrol.toUtc().toIso8601String(),
      };

  factory AbonelikBilgisi.fromJson(Map<String, dynamic> j, {DateTime? kontrol}) => AbonelikBilgisi(
        durum: AbonelikDurumu.oku(j['durum']),
        yonetici: j['yonetici'] == true,
        bitis: DateTime.tryParse('${j['bitis']}'),
        kontrol: kontrol ?? DateTime.parse(j['kontrol'] as String),
      );
}

/// Yöneticinin gördüğü abone satırı.
class Abone {
  const Abone({required this.id, required this.eposta, required this.ad, required this.durum, this.bitis});
  final String id;
  final String eposta;
  final String ad;
  final AbonelikDurumu durum;
  final DateTime? bitis;

  factory Abone.fromJson(Map<String, dynamic> j, DateTime simdi) {
    final bitis = DateTime.tryParse('${j['bitis']}');
    var durum = AbonelikDurumu.oku(j['durum']);
    if (durum == AbonelikDurumu.aktif && (bitis == null || !bitis.isAfter(simdi))) durum = AbonelikDurumu.bitti;
    return Abone(
      id: j['kullanici_id'] as String,
      eposta: j['eposta'] as String? ?? '',
      ad: j['ad'] as String? ?? '',
      durum: durum,
      bitis: bitis,
    );
  }
}

enum AboneIslemi {
  yil('1 yıl aç / uzat'),
  ay('1 ay aç / uzat'),
  iptal('Aboneliği iptal et'),
  iade('İade edildi, kapat');

  const AboneIslemi(this.ad);
  final String ad;
  bool get kapatir => this == iptal || this == iade;
}
