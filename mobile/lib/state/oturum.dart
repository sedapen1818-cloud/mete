import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/cihaz_kimligi.dart';
import '../data/hesap_servisi.dart';
import '../domain/abonelik.dart';

enum OturumEkrani { yukleniyor, giris, kilitli, acik }

/// Giriş yapan kullanıcı ve aboneliği. Uygulama yalnız [OturumEkrani.acik]
/// iken kullanılabilir.
class Oturum extends ChangeNotifier {
  Oturum(this.servis, {this.cihaz = cihazKimligi});
  final HesapServisi servis;
  final Future<String> Function() cihaz;

  /// Girişten sonra cihaz bir kez sunucuya bildirilir.
  bool _cihazBildir = false;

  static const _anahtar = 'oturum_v1';

  OturumEkrani ekran = OturumEkrani.yukleniyor;
  Jeton? _jeton;
  AbonelikBilgisi? bilgi;

  /// Son denemede sunucuya ulaşılamadı.
  bool cevrimdisi = false;

  /// Giriş/çıkışta artar; önceki oturumun geç gelen cevabı yok sayılır.
  int _nesil = 0;
  Future<void>? _suren;
  Future<Jeton>? _yenilenen;

  String get eposta => _jeton?.eposta ?? '';
  String? get kullaniciId => _jeton?.kullaniciId;
  bool get yonetici => bilgi?.yonetici ?? false;

  Future<void> baslat() async {
    final p = await SharedPreferences.getInstance();
    final ham = p.getString(_anahtar);
    if (ham != null) {
      try {
        final j = jsonDecode(ham) as Map<String, dynamic>;
        _jeton = Jeton.fromJson(j['jeton'] as Map<String, dynamic>);
        final b = j['bilgi'];
        bilgi = b == null ? null : AbonelikBilgisi.fromJson(b as Map<String, dynamic>);
      } catch (_) {
        _jeton = null;
        bilgi = null;
      }
    }
    if (_jeton == null) return _goster(OturumEkrani.giris);
    await kontrol();
  }

  /// Aboneliği sunucuya sorar. Aynı anda tek sorgu çalışır.
  Future<void> kontrol() => _suren ??= _kontrol().whenComplete(() => _suren = null);

  Future<void> _kontrol() async {
    if (_jeton == null) return;
    final n = _nesil;
    try {
      if (_cihazBildir) await _cihaziBildir();
      var b = await _yetkili(servis.durum);
      if (b.durum == AbonelikDurumu.bekliyor && !b.denemeRed && !b.yonetici) {
        await _cihaziBildir();
        b = await _yetkili(servis.durum);
      }
      if (n != _nesil) return;
      bilgi = b;
      cevrimdisi = false;
      await _sakla();
      if (n != _nesil) return;
      _goster(b.acik ? OturumEkrani.acik : OturumEkrani.kilitli);
    } on OturumBitti {
      if (n == _nesil) await _kapat();
    } on BaglantiHatasi {
      if (n != _nesil) return;
      cevrimdisi = true;
      _goster(bilgi?.cevrimdisiAcik(servis.saat()) ?? false ? OturumEkrani.acik : OturumEkrani.kilitli);
    }
  }

  Future<void> _cihaziBildir() async {
    final n = _nesil;
    final c = await cihaz();
    try {
      await _yetkili((e) => servis.denemeBaslat(e, c));
      if (n == _nesil) _cihazBildir = false;
    } on HesapHatasi {
      // Deneme başlatılamadı; durum sorgusu ne yapılacağını söyler.
    }
  }

  Future<void> giris(String eposta, String sifre) async => _ac(await servis.giris(eposta, sifre));

  /// `false`: hesap açıldı ama önce e-posta onayı gerekiyor.
  Future<bool> uyeOl(String ad, String eposta, String sifre) async {
    final j = await servis.uyeOl(ad, eposta, sifre);
    if (j == null) return false;
    await _ac(j);
    return true;
  }

  Future<void> telefonKodu(String telefon) => _yetkili((e) => servis.telefonKodu(e, telefon));

  Future<void> telefonDogrula(String telefon, String kod) async {
    final n = _nesil;
    final j = await _yetkili((e) => servis.telefonDogrula(e, telefon, kod));
    if (n == _nesil) await _ac(j);
  }

  Future<void> kodGonder(String eposta) => servis.kodGonder(eposta);

  /// Kod tek kullanımlık olduğundan, şifre reddedilirse aynı kodla yeniden
  /// denenebilsin diye doğrulanan oturum bellekte tutulur.
  (String, String, Jeton)? _dogrulanan;

  Future<void> sifreYenile(String eposta, String kod, String yeni) async {
    final d = _dogrulanan;
    final j = d != null && d.$1 == eposta && d.$2 == kod ? d.$3 : await servis.kodDogrula(eposta, kod);
    _dogrulanan = (eposta, kod, j);
    await servis.sifreDegistir(j.erisim, yeni);
    _dogrulanan = null;
    await _ac(j);
  }

  Future<void> cikis() async {
    final e = _jeton?.erisim;
    await _kapat();
    if (e == null) return;
    try {
      await servis.cikis(e);
    } on BaglantiHatasi {
      // Cihazdaki oturum zaten silindi.
    }
  }

  Future<List<Abone>> aboneler() => _yetkili(servis.aboneler);
  Future<int> iadeKurus(String id) => _yetkili((e) => servis.iadeKurus(e, id));
  Future<int?> aboneIslemi(String id, AboneIslemi i, {int? kurus}) =>
      _yetkili((e) => servis.islem(e, id, i, kurus: kurus));

  Future<void> _ac(Jeton j) async {
    _nesil++;
    _jeton = j;
    _cihazBildir = true;
    bilgi = null;
    await _sakla();
    await _suren;
    await kontrol();
  }

  Future<void> _kapat() async {
    _nesil++;
    _jeton = null;
    bilgi = null;
    cevrimdisi = false;
    _goster(OturumEkrani.giris);
    final p = await SharedPreferences.getInstance();
    await p.remove(_anahtar);
  }

  /// Süresi dolan jetonu yeniler; sunucu jetonu reddederse bir kez daha dener.
  Future<T> _yetkili<T>(Future<T> Function(String erisim) istek) async {
    final j = _jeton ?? (throw const OturumBitti());
    final eski = !servis.saat().isBefore(j.bitis.subtract(const Duration(minutes: 1)));
    if (eski) return istek((await _yenile()).erisim);
    try {
      return await istek(j.erisim);
    } on OturumBitti {
      return istek((await _yenile()).erisim);
    }
  }

  /// Yenileme jetonu tek kullanımlıktır; eşzamanlı istekler aynısını bekler.
  Future<Jeton> _yenile() => _yenilenen ??= _yenileBir().whenComplete(() => _yenilenen = null);

  Future<Jeton> _yenileBir() async {
    final n = _nesil;
    final y = await servis.yenile((_jeton ?? (throw const OturumBitti())).yenileme);
    if (n != _nesil) throw const OturumBitti();
    _jeton = y;
    await _sakla();
    return y;
  }

  Future<void> _sakla() async {
    final p = await SharedPreferences.getInstance();
    final j = _jeton;
    if (j != null) await p.setString(_anahtar, jsonEncode({'jeton': j.toJson(), 'bilgi': bilgi?.toJson()}));
  }

  void _goster(OturumEkrani e) {
    ekran = e;
    notifyListeners();
  }
}
