import 'dart:convert';

import '../domain/abonelik.dart';

/// Tek HTTP isteği: durum kodu ve gövde metni döner. Bağlantı kurulamazsa
/// [BaglantiHatasi] atar. Testte sahtesi verilir.
typedef Gonder = Future<(int, String)> Function(String metot, Uri adres, Map<String, String> baslik, String? govde);

/// Sunucuya ulaşılamadı; oturum hâlâ geçerli olabilir.
class BaglantiHatasi implements Exception {
  const BaglantiHatasi();
}

/// Oturum artık geçersiz; yeniden giriş gerekir.
class OturumBitti implements Exception {
  const OturumBitti();
}

/// Kullanıcıya gösterilecek hata.
class HesapHatasi implements Exception {
  const HesapHatasi(this.mesaj);
  final String mesaj;
}

class Jeton {
  const Jeton({required this.erisim, required this.yenileme, required this.bitis, required this.kullaniciId, required this.eposta});
  final String erisim;
  final String yenileme;
  final DateTime bitis;
  final String kullaniciId;
  final String eposta;

  Map<String, dynamic> toJson() => {
        'erisim': erisim,
        'yenileme': yenileme,
        'bitis': bitis.toUtc().toIso8601String(),
        'kullaniciId': kullaniciId,
        'eposta': eposta,
      };

  factory Jeton.fromJson(Map<String, dynamic> j) => Jeton(
        erisim: j['erisim'] as String,
        yenileme: j['yenileme'] as String,
        bitis: DateTime.parse(j['bitis'] as String),
        kullaniciId: j['kullaniciId'] as String,
        eposta: j['eposta'] as String,
      );
}

/// Supabase Auth ve abonelik uçları. Şifre yalnız istekle gider; saklanmaz ve
/// günlüğe yazılmaz.
class HesapServisi {
  HesapServisi({required String adres, required this.anahtar, required this.gonder, DateTime Function()? saat})
      : _adres = adres.endsWith('/') ? adres.substring(0, adres.length - 1) : adres,
        saat = saat ?? DateTime.now;

  final String _adres;

  /// Herkese açık (publishable) anahtar. Gizli anahtar buraya yazılmaz.
  final String anahtar;
  final Gonder gonder;
  final DateTime Function() saat;

  Future<(int, Object?)> _iste(String metot, String yol, {Object? govde, String? erisim}) async {
    final (kod, metin) = await gonder(
      metot,
      Uri.parse('$_adres$yol'),
      {'apikey': anahtar, 'Content-Type': 'application/json', if (erisim != null) 'Authorization': 'Bearer $erisim'},
      govde == null ? null : jsonEncode(govde),
    );
    // Yoğunluk ve sunucu arızası kullanıcının oturumunu kapatmamalı.
    if (kod >= 500 || kod == 408) throw const BaglantiHatasi();
    try {
      return (kod, metin.isEmpty ? null : jsonDecode(metin));
    } on FormatException {
      throw const BaglantiHatasi();
    }
  }

  Jeton? _jeton(Object? j) {
    if (j case {
      'access_token': final String erisim,
      'refresh_token': final String yenileme,
      'expires_in': final num sure,
      'user': {'id': final String id},
    }) {
      final eposta = (j['user'] as Map)['email'];
      return Jeton(
        erisim: erisim,
        yenileme: yenileme,
        bitis: saat().add(Duration(seconds: sure.toInt())),
        kullaniciId: id,
        eposta: eposta is String ? eposta : '',
      );
    }
    return null;
  }

  static HesapHatasi _hata(int kod, Object? j) {
    final ad = j is Map ? (j['error_code'] ?? j['code']) : null;
    if (kod == 429) return const HesapHatasi('Çok fazla deneme yapıldı. Biraz bekleyip tekrar deneyin.');
    return HesapHatasi(switch (ad) {
      'invalid_credentials' => 'E-posta ya da şifre yanlış.',
      'email_not_confirmed' => 'E-postanıza gelen bağlantıyla hesabınızı onaylayın.',
      'user_already_exists' || 'email_exists' => 'Bu e-postayla bir hesap var. Giriş yapın.',
      'weak_password' => 'Şifre çok kolay. Daha uzun bir şifre seçin.',
      'email_address_invalid' || 'validation_failed' => 'E-posta adresini kontrol edin.',
      'otp_expired' => 'Kod yanlış ya da süresi dolmuş. Yeni kod isteyin.',
      'same_password' => 'Yeni şifre eskisinden farklı olmalı.',
      'phone_exists' => 'Bu telefon başka bir hesapta kayıtlı. O hesapla giriş yapın.',
      'sms_send_failed' => 'SMS gönderilemedi. Numarayı kontrol edip tekrar deneyin.',
      'signup_disabled' => 'Yeni üyelik şu an kapalı.',
      _ => 'İşlem yapılamadı. Tekrar deneyin.',
    });
  }

  Future<Jeton> giris(String eposta, String sifre) async {
    final (kod, j) = await _iste('POST', '/auth/v1/token?grant_type=password', govde: {'email': eposta, 'password': sifre});
    return (kod == 200 ? _jeton(j) : null) ?? (throw _hata(kod, j));
  }

  /// Sunucu e-posta onayı istiyorsa `null` döner.
  Future<Jeton?> uyeOl(String ad, String eposta, String sifre) async {
    final (kod, j) = await _iste('POST', '/auth/v1/signup', govde: {
      'email': eposta,
      'password': sifre,
      'data': {'ad': ad},
    });
    if (kod != 200) throw _hata(kod, j);
    return _jeton(j);
  }

  /// Şifre yenileme kodunu e-postayla ister. Hesap olmasa da sunucu aynı cevabı
  /// verir; böylece kimin üye olduğu anlaşılmaz.
  Future<void> kodGonder(String eposta) async {
    final (kod, j) = await _iste('POST', '/auth/v1/recover', govde: {'email': eposta});
    if (kod != 200) throw _hata(kod, j);
  }

  /// E-postadaki kodu tek kullanımlık olarak oturuma çevirir.
  Future<Jeton> kodDogrula(String eposta, String kodMetni) async {
    final (kod, j) = await _iste('POST', '/auth/v1/verify', govde: {'type': 'recovery', 'email': eposta, 'token': kodMetni});
    return (kod == 200 ? _jeton(j) : null) ?? (throw _hata(kod, j));
  }

  /// Numaraya SMS ile kod gönderir.
  Future<void> telefonKodu(String erisim, String telefon) async {
    final (kod, j) = await _iste('PUT', '/auth/v1/user', govde: {'phone': telefon}, erisim: erisim);
    if (kod == 401) throw const OturumBitti();
    if (kod != 200) throw _hata(kod, j);
  }

  /// SMS kodunu doğrular; sunucu yeni oturum verir.
  Future<Jeton> telefonDogrula(String erisim, String telefon, String kodMetni) async {
    final (kod, j) = await _iste(
      'POST',
      '/auth/v1/verify',
      govde: {'type': 'phone_change', 'phone': telefon, 'token': kodMetni},
      erisim: erisim,
    );
    return (kod == 200 ? _jeton(j) : null) ?? (throw _hata(kod, j));
  }

  /// Şifreyi değiştirir ve öteki cihazlardaki oturumları kapatır.
  Future<void> sifreDegistir(String erisim, String yeni) async {
    final (kod, j) = await _iste('PUT', '/auth/v1/user', govde: {'password': yeni}, erisim: erisim);
    if (kod != 200) throw _hata(kod, j);
    try {
      await _iste('POST', '/auth/v1/logout?scope=others', erisim: erisim);
    } on BaglantiHatasi {
      // Şifre değişti; kullanıcıyı hata ile durdurma.
    }
  }

  Future<Jeton> yenile(String yenileme) async {
    final (kod, j) = await _iste('POST', '/auth/v1/token?grant_type=refresh_token', govde: {'refresh_token': yenileme});
    if (kod == 429) throw const BaglantiHatasi();
    return (kod == 200 ? _jeton(j) : null) ?? (throw const OturumBitti());
  }

  Future<void> cikis(String erisim) => _iste('POST', '/auth/v1/logout?scope=local', erisim: erisim);

  Future<AbonelikBilgisi> durum(String erisim) async {
    final (kod, j) = await _iste('POST', '/rest/v1/rpc/abonelik_durumum', govde: const {}, erisim: erisim);
    if (kod == 401) throw const OturumBitti();
    if (kod != 200 || j is! List) throw const BaglantiHatasi();
    if (j.isEmpty) throw const OturumBitti(); // hesap silinmiş
    return AbonelikBilgisi.fromJson((j.first as Map).cast(), kontrol: saat());
  }

  /// Cihazı bildirir; ilk kez görülüyorsa sunucu ücretsiz denemeyi başlatır.
  Future<void> denemeBaslat(String erisim, String cihaz) => _rpc(erisim, 'deneme_baslat', {'p_cihaz': cihaz});

  Future<List<Abone>> aboneler(String erisim) async {
    final (kod, j) = await _iste(
      'GET',
      '/rest/v1/abonelikler?select=kullanici_id,eposta,ad,durum,bitis,ayni_ip&order=created_at.desc',
      erisim: erisim,
    );
    if (kod == 401) throw const OturumBitti();
    if (kod != 200 || j is! List) throw _hata(kod, j);
    return [for (final e in j) Abone.fromJson((e as Map).cast(), saat())];
  }

  /// Şimdi iade edilirse geri ödenecek tutar. Sunucu hesaplar.
  Future<int> iadeKurus(String erisim, String aboneId) async =>
      await _rpc(erisim, 'abonelik_iade_kurus', {'p_kullanici': aboneId}) ?? 0;

  /// [kurus] alınan ödeme (yalnız açma/uzatma). İadede iade tutarı döner.
  Future<int?> islem(String erisim, String aboneId, AboneIslemi i, {int? kurus}) =>
      _rpc(erisim, 'abonelik_islem', {'p_kullanici': aboneId, 'p_islem': i.name, 'p_kurus': ?kurus});

  Future<int?> _rpc(String erisim, String ad, Map<String, Object> govde) async {
    final (kod, j) = await _iste('POST', '/rest/v1/rpc/$ad', govde: govde, erisim: erisim);
    if (kod == 401) throw const OturumBitti();
    if (kod >= 300) throw _hata(kod, j);
    return j as int?;
  }
}
