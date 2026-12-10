import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/ayarlar.dart';
import '../domain/hesap.dart';
import '../domain/katalog.dart';

/// Uygulama durumu: aktif teklif ve usta ayarları. Cihazda saklanır
/// (internet gerekmez).
class Uygulama extends ChangeNotifier {
  static const _ayarAnahtar = 'ayarlar_v2';
  static const _teklifAnahtar = 'teklif_v2';

  FiyatAyarlari ayarlar = FiyatAyarlari();
  ProjeTuru proje = projeTurleri.first;
  String musteriAdi = '';

  /// Poz id → 3D çizim görüntüsü (PNG); teklif PDF'ine eklenir.
  final Map<String, Uint8List> cizimler = {};
  String musteriTelefon = '';
  int daireSayisi = 1;
  List<Kalem> kalemler = [];
  TeklifEkleri ekler = const TeklifEkleri();

  TeklifSonucu get sonuc => teklifHesapla(kalemler, ayarlar, ekler);

  Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    ayarlar = FiyatAyarlari.decode(p.getString(_ayarAnahtar));
    final ham = p.getString(_teklifAnahtar);
    if (ham != null) {
      try {
        final j = jsonDecode(ham) as Map<String, dynamic>;
        proje = projeTurleri.firstWhere((x) => x.id == j['proje'], orElse: () => projeTurleri.first);
        musteriAdi = j['musteriAdi'] as String? ?? '';
        musteriTelefon = j['musteriTelefon'] as String? ?? '';
        daireSayisi = (j['daireSayisi'] as int?) ?? 1;
        ekler = TeklifEkleri.fromJson(j['ekler'] as Map<String, dynamic>?);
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

  Future<void> _kaydet() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _teklifAnahtar,
      jsonEncode({
        'proje': proje.id,
        'musteriAdi': musteriAdi,
        'musteriTelefon': musteriTelefon,
        'daireSayisi': daireSayisi,
        'ekler': ekler.toJson(),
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
    musteriAdi = '';
    musteriTelefon = '';
    notifyListeners();
    _kaydet();
  }

  Future<void> ayarKaydet(FiyatAyarlari a) async {
    ayarlar = a;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_ayarAnahtar, a.encode());
  }
}
