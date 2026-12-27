import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/ayarlar.dart';
import '../domain/hesap.dart';
import '../domain/katalog.dart';
import '../domain/teklif_kaydi.dart';

/// Uygulama durumu: aktif teklif ve usta ayarları. Cihazda saklanır
/// (internet gerekmez).
class Uygulama extends ChangeNotifier {
  static const _ayarAnahtar = 'ayarlar_v2';
  static const _teklifAnahtar = 'teklif_v2';
  static const _arsivAnahtar = 'arsiv_v1';
  static const _surumAnahtar = 'fiyat_surumu';
  static const _sahipAnahtar = 'veri_sahibi';

  /// Aynı cihazı kullanan hesapların verisi ayrı durur. Cihazda ilk giriş yapan
  /// hesap, girişten önceki verinin sahibi olur ve ek almaz.
  String _ek = '';

  FiyatAyarlari ayarlar = FiyatAyarlari();
  ProjeTuru proje = projeTurleri.first;
  String musteriAdi = '';

  /// Poz id → 3D çizim görüntüsü (PNG); teklif PDF'ine eklenir.
  final Map<String, Uint8List> cizimler = {};
  String musteriTelefon = '';
  int daireSayisi = 1;
  List<Kalem> kalemler = [];
  TeklifEkleri ekler = const TeklifEkleri();

  /// Kaydedilmiş teklif revizyonları (en yeni başta). Değişmezler.
  List<TeklifKaydi> arsiv = [];

  /// Fiyat ayarları sürümü: panelde her kayıtta 1 artar.
  int fiyatSurumu = 1;

  /// Düzenlenen teklif arşivden açıldıysa numarası (yeni kayıt revizyon olur).
  String? aktifNo;

  TeklifSonucu get sonuc => teklifHesapla(kalemler, ayarlar, ekler);

  Future<void> yukle({String? hesap}) async {
    final p = await SharedPreferences.getInstance();
    if (hesap != null) {
      final sahip = p.getString(_sahipAnahtar);
      if (sahip == null) await p.setString(_sahipAnahtar, hesap);
      _ek = sahip == null || sahip == hesap ? '' : '_$hesap';
    }
    _sifirla();
    ayarlar = FiyatAyarlari.decode(p.getString('$_ayarAnahtar$_ek'));
    fiyatSurumu = p.getInt('$_surumAnahtar$_ek') ?? 1;
    final ar = p.getString('$_arsivAnahtar$_ek');
    if (ar != null) {
      try {
        arsiv = [for (final e in (jsonDecode(ar) as List).cast<Map<String, dynamic>>()) TeklifKaydi.fromJson(e)];
      } catch (_) {
        arsiv = [];
      }
    }
    final ham = p.getString('$_teklifAnahtar$_ek');
    if (ham != null) {
      try {
        final j = jsonDecode(ham) as Map<String, dynamic>;
        proje = projeTurleri.firstWhere((x) => x.id == j['proje'], orElse: () => projeTurleri.first);
        musteriAdi = j['musteriAdi'] as String? ?? '';
        musteriTelefon = j['musteriTelefon'] as String? ?? '';
        daireSayisi = (j['daireSayisi'] as int?) ?? 1;
        ekler = TeklifEkleri.fromJson(j['ekler'] as Map<String, dynamic>?);
        aktifNo = j['aktifNo'] as String?;
        kalemler = [
          for (final e in (j['kalemler'] as List? ?? const []))
            ?Kalem.fromJson(e as Map<String, dynamic>),
        ];
      } catch (_) {
        kalemler = [];
      }
    }
    notifyListeners();
  }

  /// Önceki hesabın verisi ekranda kalmasın.
  void _sifirla() {
    proje = projeTurleri.first;
    musteriAdi = '';
    musteriTelefon = '';
    daireSayisi = 1;
    kalemler = [];
    ekler = const TeklifEkleri();
    arsiv = [];
    aktifNo = null;
    cizimler.clear();
  }

  Future<void> _kaydet() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      '$_teklifAnahtar$_ek',
      jsonEncode({
        'proje': proje.id,
        'musteriAdi': musteriAdi,
        'musteriTelefon': musteriTelefon,
        'daireSayisi': daireSayisi,
        'ekler': ekler.toJson(),
        'aktifNo': ?aktifNo,
        'kalemler': [for (final k in kalemler) k.toJson()],
      }),
    );
  }

  void projeSec(ProjeTuru p) {
    proje = p;
    notifyListeners();
    _kaydet();
  }

  void musteri({String? ad, String? telefon}) {
    musteriAdi = ad ?? musteriAdi;
    musteriTelefon = telefon ?? musteriTelefon;
    _kaydet();
  }

  void daireAyarla(int d) {
    daireSayisi = d < 1 ? 1 : d;
    notifyListeners();
    _kaydet();
  }

  void eklerAyarla(TeklifEkleri e) {
    ekler = e;
    notifyListeners();
    _kaydet();
  }

  void kalemKaydet(Kalem k) {
    final i = kalemler.indexWhere((x) => x.id == k.id);
    kalemler = [...kalemler];
    if (i < 0) {
      kalemler.add(k);
    } else {
      kalemler[i] = k;
    }
    notifyListeners();
    _kaydet();
  }

  void kalemSil(String id) {
    kalemler = kalemler.where((k) => k.id != id).toList();
    notifyListeners();
    _kaydet();
  }

  void yeniTeklif() {
    kalemler = [];
    ekler = const TeklifEkleri();
    aktifNo = null;
    musteriAdi = '';
    musteriTelefon = '';
    notifyListeners();
    _kaydet();
  }

  Future<void> ayarKaydet(FiyatAyarlari a) async {
    ayarlar = a;
    fiyatSurumu++;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('$_ayarAnahtar$_ek', a.encode());
    await p.setInt('$_surumAnahtar$_ek', fiyatSurumu);
  }

  /// Aktif teklifi güncel fiyatlarla değişmez bir kayıt olarak arşive ekler.
  /// Arşivden açılmış teklifse aynı numarayla yeni revizyon olur.
  Future<TeklifKaydi> teklifKaydet({DateTime? simdi}) async {
    final t = simdi ?? DateTime.now();
    final no = aktifNo ?? _yeniNo(t);
    final rev = arsiv.where((k) => k.no == no).fold<int>(0, (m, k) => k.revizyon > m ? k.revizyon : m) + 1;
    final kayit = TeklifKaydi.olustur(
      no: no,
      revizyon: rev,
      tarih: t,
      musteriAdi: musteriAdi,
      musteriTelefon: musteriTelefon,
      projeId: proje.id,
      projeAd: proje.ad,
      fiyatSurumu: fiyatSurumu,
      kalemler: kalemler,
      ayarlar: ayarlar,
      ekler: ekler,
    );
    arsiv = [kayit, ...arsiv];
    aktifNo = no;
    notifyListeners();
    await _kaydet();
    final p = await SharedPreferences.getInstance();
    await p.setString('$_arsivAnahtar$_ek', jsonEncode([for (final k in arsiv) k.toJson()]));
    return kayit;
  }

  /// Kaydı düzenlemek için aktif teklife yükler. Tutarlar güncel fiyatlarla
  /// yeniden hesaplanır; kaydedilince yeni revizyon olur, eski kayıt değişmez.
  void revizyonAc(TeklifKaydi k) {
    kalemler = k.kalemler;
    ekler = k.ekler;
    musteriAdi = k.musteriAdi;
    musteriTelefon = k.musteriTelefon;
    proje = projeTurleri.firstWhere((x) => x.id == k.projeId, orElse: () => proje);
    aktifNo = k.no;
    notifyListeners();
    _kaydet();
  }

  String _yeniNo(DateTime t) {
    String iki(int n) => n.toString().padLeft(2, '0');
    final taban = 'T-${t.year}${iki(t.month)}${iki(t.day)}-${iki(t.hour)}${iki(t.minute)}';
    var no = taban;
    for (var i = 2; arsiv.any((k) => k.no == no); i++) {
      no = '$taban-$i';
    }
    return no;
  }
}
