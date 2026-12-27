/// Fiyat listesinin tablo hali: Excel'e gider, Excel'den geri gelir.
///
/// Bütün satırlar aynı beş sütunu kullanır (PVC, alüminyum, ürün, genel):
/// Tür | Ad | Birim | Fiyat | Kg/m. Okuma tahmin yapmaz: anlaşılmayan satır
/// hata olarak gösterilir ve uygulanmaz.
library;

import 'ayarlar.dart';
import 'hesap.dart';
import 'katalog.dart';

const tabloBasliklari = ['Tür', 'Ad', 'Birim', 'Fiyat', 'Kg/m'];
const enFazlaSatir = 2000;

class _Genel {
  const _Genel(this.ad, this.birim, this.oku, this.yaz);
  final String ad;
  final String birim;
  final int Function(FiyatAyarlari) oku;
  final FiyatAyarlari Function(FiyatAyarlari, int) yaz;
}

const _aluOrtak = 'Alüminyum ortak fiyat';

final _genel = [
  _Genel('PVC ortak fiyat', 'mtül', (a) => a.pvcMtul, (a, k) => a.kopya(pvcMtul: k)),
  _Genel(_aluOrtak, 'kg', (a) => a.aluKg, (a, k) => a.kopya(aluKg: k)),
  _Genel('Cam (4+16+4 ısıcam)', 'm²', (a) => a.camM2, (a, k) => a.kopya(camM2: k)),
  _Genel('Kumanda', 'adet', (a) => a.kumandaFiyat, (a, k) => a.kopya(kumandaFiyat: k)),
  _Genel('Aksesuar', 'adet', (a) => a.aksesuarAdet, (a, k) => a.kopya(aksesuarAdet: k)),
  _Genel('İşçilik', 'm²', (a) => a.iscilikM2, (a, k) => a.kopya(iscilikM2: k)),
  _Genel('Montaj', 'adet', (a) => a.montajAdet, (a, k) => a.kopya(montajAdet: k)),
  _Genel('Nakliye', 'teklif', (a) => a.nakliye, (a, k) => a.kopya(nakliye: k)),
  for (final e in sabitEtiketleri.entries)
    _Genel(e.value, e.key == 'kutu_profil_m' ? 'metre' : 'adet', (a) => a.sabit(e.key), (a, k) => a.kopya(sabitler: {...a.sabitler, e.key: k})),
];

final _urunler = [for (final u in tumUrunler.values) if (u.olcuTipi != OlcuTipi.dograma && u.altUrunler.isEmpty) u];

/// Kuruşu Excel'in Türkçe sayı biçiminde yazar: 32050 → "320,50".
String fiyatMetni(int kurus) => kurus % 100 == 0 ? '${kurus ~/ 100}' : '${kurus ~/ 100},${(kurus % 100).toString().padLeft(2, '0')}';

/// Gramı kg/m olarak yazar: 1250 → "1,25".
String kgMetni(int gram) {
  final kesir = (gram % 1000).toString().padLeft(3, '0').replaceAll(RegExp(r'0+$'), '');
  return kesir.isEmpty ? '${gram ~/ 1000}' : '${gram ~/ 1000},$kesir';
}

/// Fiyat metnini kuruşa çevirir: "1.500,50", "1500.5", "1.500", "320 TL".
/// İkiden fazla ondalık kuruşa yarım yukarı yuvarlanır. Geçersizse null.
int? fiyatOku(String metin, [ParaBirimi pb = ParaBirimi.tryTl]) {
  var t = metin.replaceAll(pb.sembol, '').replaceAll(pb.kod, '').replaceAll(RegExp(r'\s'), '');
  if (pb == ParaBirimi.tryTl) t = t.replaceAll('₺', '');
  final virgul = t.lastIndexOf(','), nokta = t.lastIndexOf('.');
  if (virgul >= 0 && nokta >= 0) {
    // İkisi de varsa sondaki ondalık ayırıcıdır, öteki binlik.
    final binlik = virgul > nokta ? r'\.' : ',';
    if (!RegExp('^\\d{1,3}(?:$binlik\\d{3})+[.,]\\d+\$').hasMatch(t)) return null;
    t = virgul > nokta ? t.replaceAll('.', '').replaceAll(',', '.') : t.replaceAll(',', '');
  } else if (RegExp(r'^[1-9]\d{0,2}(\.\d{3})+$').hasMatch(t)) {
    t = t.replaceAll('.', '');
  } else {
    t = t.replaceAll(',', '.');
  }
  final m = RegExp(r'^(\d{1,10})(?:\.(\d+))?$').firstMatch(t);
  if (m == null) return null;
  final kesir = (m.group(2) ?? '').padRight(3, '0');
  return int.parse(m.group(1)!) * 100 + int.parse(kesir.substring(0, 2)) + (kesir.codeUnitAt(2) >= 0x35 ? 1 : 0);
}

/// "1,25" veya "1.25" kg/m → 1250 gram. 0–20 kg/m dışı geçersiz (null).
int? gramOku(String metin) {
  final m = RegExp(r'^(\d{1,2})(?:[.,](\d+))?$').firstMatch(metin.replaceAll(RegExp(r'\s|kg/m'), ''));
  if (m == null) return null;
  final kesir = (m.group(2) ?? '').padRight(4, '0');
  final g = int.parse(m.group(1)!) * 1000 + int.parse(kesir.substring(0, 3)) + (kesir.codeUnitAt(3) >= 0x35 ? 1 : 0);
  return g > 0 && g < 20000 ? g : null;
}

/// Güncel fiyatların tablosu (ilk satır başlık).
List<List<String>> fiyatTablosu(FiyatAyarlari a) => [
      tabloBasliklari,
      for (final alu in const [false, true])
        for (final s in a.aktifSeriler(aluminyum: alu)) [s.tur, s.ad, s.birim, fiyatMetni(s.kurus), s.gramM > 0 ? kgMetni(s.gramM) : ''],
      for (final u in _urunler) ['Ürün', u.ad, a.fiyat(u).birim.etiket, fiyatMetni(a.fiyat(u).kurus), ''],
      for (final g in _genel) ['Genel', g.ad, g.birim, fiyatMetni(g.oku(a)), g.ad == _aluOrtak ? kgMetni((a.aluKgM * 1000).round()) : ''],
    ];

/// Excel'e yapıştırılabilen metin (sekme ayırıcılı).
String tabloMetni(List<List<String>> t) => t.map((r) => r.map((h) => h.replaceAll(RegExp(r'[\t\r\n]+'), ' ')).join('\t')).join('\n');

/// Excel'den kopyalanan (sekme) veya CSV (; ya da ,) metni hücrelere ayırır.
List<List<String>> metniAyir(String metin) {
  final ilk = metin.replaceFirst('\uFEFF', '');
  final baslik = ilk.trimLeft().split('\n').first;
  final ayir = baslik.contains('\t') ? '\t' : baslik.contains(';') ? ';' : ',';
  final satirlar = <List<String>>[];
  var satir = <String>[];
  final h = StringBuffer();
  var tirnak = false;
  void hucre() {
    satir.add(h.toString().trim());
    h.clear();
  }

  for (var i = 0; i < ilk.length; i++) {
    final c = ilk[i];
    if (tirnak) {
      if (c != '"') {
        h.write(c);
      } else if (i + 1 < ilk.length && ilk[i + 1] == '"') {
        h.write('"');
        i++;
      } else {
        tirnak = false;
      }
    } else if (c == '"' && h.isEmpty) {
      tirnak = true;
    } else if (c == ayir) {
      hucre();
    } else if (c == '\n') {
      hucre();
      satirlar.add(satir);
      satir = [];
    } else if (c != '\r') {
      h.write(c);
    }
  }
  hucre();
  satirlar.add(satir);
  return satirlar;
}

/// Yüklemede değişecek bir fiyat. [eski] boşsa yeni kayıttır.
class FiyatDegisikligi {
  const FiyatDegisikligi({required this.tur, required this.ad, required this.eski, required this.yeni});
  final String tur;
  final String ad;
  final String? eski;
  final String yeni;
}

/// Tablonun okunmuş hali. Kullanıcı onaylamadan [sonuc] uygulanmaz.
class FiyatYukleme {
  const FiyatYukleme({required this.sonuc, required this.degisiklikler, required this.hatalar, required this.ayni});
  final FiyatAyarlari sonuc;
  final List<FiyatDegisikligi> degisiklikler;

  /// (Excel satır no, neden)
  final List<(int, String)> hatalar;

  /// Fiyatı zaten aynı olan satır sayısı.
  final int ayni;
}

const _birimAdlari = {
  'm2': 'm²', 'metrekare': 'm²', //
  'mtul': 'mtül', 'metretul': 'mtül', 'mt': 'mtül', 'm': 'mtül', 'metre': 'mtül',
  'kg': 'kg', 'kilo': 'kg',
};

/// Tabloyu güncel ayarlarla karşılaştırır. Listede olmayan fiyatlar değişmez.
FiyatYukleme tabloOku(List<List<String>> tablo, FiyatAyarlari a) {
  final hatalar = <(int, String)>[];
  final degisen = <FiyatDegisikligi>[];
  var ayni = 0;
  FiyatYukleme bitir() => FiyatYukleme(sonuc: a, degisiklikler: degisen, hatalar: hatalar, ayni: ayni);

  String sade(String s) => adAnahtari(s).replaceAll(RegExp('[^a-z0-9]'), '');
  final bi = tablo.indexWhere((r) => r.any((h) => h.trim().isNotEmpty));
  if (bi < 0) {
    hatalar.add((1, 'Tablo boş.'));
    return bitir();
  }
  final baslik = [for (final h in tablo[bi]) sade(h)];
  int sutun(List<String> adlar) => baslik.indexWhere(adlar.contains);
  final cTur = sutun(['tur']), cAd = sutun(['ad', 'seri', 'seriadi', 'urun', 'urunadi']), cBirim = sutun(['birim']);
  final cFiyat = sutun(['fiyat', 'birimfiyat']), cKg = sutun(['kgm', 'agirlik', 'agirlikkgm']);
  if (cTur < 0 || cAd < 0 || cFiyat < 0) {
    hatalar.add((bi + 1, 'Başlık satırında Tür, Ad ve Fiyat sütunları olmalı.'));
    return bitir();
  }
  if (tablo.length - bi - 1 > enFazlaSatir) {
    hatalar.add((bi + 1, 'Bir seferde en fazla $enFazlaSatir satır yüklenebilir.'));
    return bitir();
  }

  final gorulen = <String>{};
  for (var i = bi + 1; i < tablo.length; i++) {
    final r = tablo[i];
    if (r.every((h) => h.trim().isEmpty)) continue;
    void hata(String m) => hatalar.add((i + 1, m));
    String h(int c) => c >= 0 && c < r.length ? r[c].trim() : '';

    final tur = switch (sade(h(cTur))) {
      'pvc' || 'pvcseri' => 'PVC seri',
      'alu' || 'aluseri' || 'aluminyum' || 'aluminyumseri' => 'Alüminyum seri',
      'urun' => 'Ürün',
      'genel' => 'Genel',
      _ => null,
    };
    final ad = h(cAd).replaceAll(RegExp(r'\s+'), ' ');
    if (tur == null) {
      hata('Tür "${h(cTur)}" anlaşılmadı. PVC seri, Alüminyum seri, Ürün veya Genel yazın.');
      continue;
    }
    if (ad.isEmpty || ad.length > 80) {
      hata(ad.isEmpty ? 'Ad boş.' : 'Ad 80 harften uzun.');
      continue;
    }
    if (!gorulen.add('$tur|${adAnahtari(ad)}')) {
      hata('"$ad" listede iki kez var; ilk satır kullanıldı.');
      continue;
    }
    final kurus = fiyatOku(h(cFiyat), a.paraBirimi);
    if (kurus == null) {
      hata(h(cFiyat).isEmpty ? '"$ad" için fiyat boş.' : '"$ad" fiyatı okunamadı: ${h(cFiyat)}');
      continue;
    }
    final birimHam = h(cBirim);
    final birim = _birimAdlari[sade(birimHam)];
    final kgHam = h(cKg);
    final gram = kgHam.isEmpty ? null : gramOku(kgHam);

    void yaz(FiyatAyarlari yeni, String? eskiMetin, String yeniMetin) {
      if (eskiMetin == yeniMetin) {
        ayni++;
      } else {
        degisen.add(FiyatDegisikligi(tur: tur, ad: ad, eski: eskiMetin, yeni: yeniMetin));
        a = yeni;
      }
    }

    String metin(int k, String b, [int g = 0]) => '${paraYaz(k, a.paraBirimi)}/$b${g > 0 ? ' · ${kgMetni(g)} kg/m' : ''}';

    switch (tur) {
      case 'PVC seri' || 'Alüminyum seri':
        final alu = tur == 'Alüminyum seri';
        final olmali = alu ? 'kg' : 'mtül';
        if (birimHam.isNotEmpty && birim != olmali) {
          hata('"$ad": $tur birimi $olmali olmalı.');
        } else if (kurus == 0) {
          hata('"$ad": seri fiyatı 0 olamaz.');
        } else if (alu && kgHam.isNotEmpty && gram == null) {
          hata('"$ad": Kg/m değeri okunamadı: $kgHam');
        } else {
          final eski = a.seriAdla(ad, aluminyum: alu);
          final g = alu ? gram ?? eski?.gramM ?? 0 : 0;
          yaz(
            a.seriYaz(ad: ad, aluminyum: alu, kurus: kurus, gramM: g),
            eski == null || !eski.aktif ? null : metin(eski.kurus, olmali, eski.gramM),
            metin(kurus, olmali, g),
          );
        }
      case 'Ürün':
        final u = _urunler.where((u) => adAnahtari(u.ad) == adAnahtari(ad)).firstOrNull;
        if (u == null) {
          hata('"$ad" adlı ürün yok.');
        } else if (birimHam.isNotEmpty && birim != 'm²' && birim != 'mtül') {
          hata('"$ad": birim m² veya mtül olmalı.');
        } else {
          final eski = a.fiyat(u);
          final b = birimHam.isEmpty ? eski.birim : birim == 'm²' ? Birim.m2 : Birim.mtul;
          yaz(a.kopya(urunFiyatlari: {...a.urunFiyatlari, u.id: UrunFiyati(b, kurus)}), metin(eski.kurus, eski.birim.etiket), metin(kurus, b.etiket));
        }
      default:
        final g = _genel.where((g) => adAnahtari(g.ad) == adAnahtari(ad)).firstOrNull;
        if (g == null) {
          hata('"$ad" adlı genel fiyat yok.');
        } else if (birimHam.isNotEmpty && sade(birimHam) != sade(g.birim) && birim != g.birim) {
          hata('"$ad": birim ${g.birim} olmalı.');
        } else if (g.ad == _aluOrtak) {
          if (kgHam.isNotEmpty && gram == null) {
            hata('"$ad": Kg/m değeri okunamadı: $kgHam');
          } else {
            final eskiG = (a.aluKgM * 1000).round();
            final yeniG = gram ?? eskiG;
            yaz(a.kopya(aluKg: kurus, aluKgM: yeniG / 1000), metin(a.aluKg, 'kg', eskiG), metin(kurus, 'kg', yeniG));
          }
        } else {
          yaz(g.yaz(a, kurus), metin(g.oku(a), g.birim), metin(kurus, g.birim));
        }
    }
  }
  return bitir();
}
