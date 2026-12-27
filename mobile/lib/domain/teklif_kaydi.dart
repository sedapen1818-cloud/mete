import 'dart:convert';

import 'ayarlar.dart';
import 'hesap.dart';

/// Hesap kuralı sürümü (docs/domain/calculation-spec.md). Kural değişirse artırılır.
const hesapKuralSurumu = 2;

/// Kaydedilmiş teklifin bir kalem satırı: o anki tutarlar (kuruş, KDV hariç).
class KayitSatiri {
  const KayitSatiri({required this.baslik, required this.olcu, required this.netKurus, required this.dokum});
  final String baslik;
  final String olcu;
  final int netKurus;
  final List<(String, int)> dokum;

  Map<String, Object> toJson() => {
        'baslik': baslik,
        'olcu': olcu,
        'netKurus': netKurus,
        'dokum': [for (final d in dokum) {'ad': d.$1, 'kurus': d.$2}],
      };

  static KayitSatiri fromJson(Map<String, dynamic> j) => KayitSatiri(
        baslik: j['baslik'] as String,
        olcu: j['olcu'] as String,
        netKurus: j['netKurus'] as int,
        dokum: [
          for (final d in (j['dokum'] as List).cast<Map<String, dynamic>>()) (d['ad'] as String, d['kurus'] as int),
        ],
      );
}

/// Arşive kaydedilmiş teklif revizyonu. Değişmez: oluşturulduğu andaki fiyat
/// ayarlarını, hesap kuralı sürümünü ve tüm tutarları saklar (ADR-004).
/// Fiyatlar sonradan değişse de bu kayıt değişmez; güncel fiyat yeni revizyondur.
class TeklifKaydi {
  const TeklifKaydi({
    required this.no,
    required this.revizyon,
    required this.tarih,
    required this.musteriAdi,
    required this.musteriTelefon,
    required this.projeId,
    required this.projeAd,
    required this.kuralSurumu,
    required this.fiyatSurumu,
    required this.ayarlarJson,
    required this.kalemlerJson,
    required this.ekler,
    required this.satirlar,
    required this.kalemToplami,
    required this.iskonto,
    required this.nakliye,
    required this.ekMaliyet,
    required this.araToplam,
    required this.kdv,
    required this.paraBirimi,
  });

  /// Teklif numarası (revizyonlar aynı numarayı paylaşır).
  final String no;
  final int revizyon;
  final DateTime tarih;
  final String musteriAdi;
  final String musteriTelefon;
  final String projeId;
  final String projeAd;
  final int kuralSurumu;

  /// Kayıt anındaki fiyat ayarları sürüm numarası (panelde her kayıtta artar).
  final int fiyatSurumu;

  /// Kayıt anındaki fiyat ayarlarının tam kopyası (PDF yeniden üretimi için).
  final String ayarlarJson;
  final List<Map<String, dynamic>> kalemlerJson;
  final TeklifEkleri ekler;
  final List<KayitSatiri> satirlar;
  final int kalemToplami;
  final int iskonto;
  final int nakliye;
  final int ekMaliyet;
  final int araToplam;
  final int kdv;
  final String paraBirimi;

  int get toplam => araToplam + kdv;
  String get etiket => revizyon == 1 ? no : '$no rev.$revizyon';

  FiyatAyarlari get ayarlar => FiyatAyarlari.decode(ayarlarJson);
  List<Kalem> get kalemler => [for (final j in kalemlerJson) ?Kalem.fromJson(j)];

  ParaBirimi get pb => ParaBirimi.values.firstWhere((p) => p.kod == paraBirimi, orElse: () => ParaBirimi.tryTl);

  static TeklifKaydi olustur({
    required String no,
    required int revizyon,
    required DateTime tarih,
    required String musteriAdi,
    required String musteriTelefon,
    required String projeId,
    required String projeAd,
    required int fiyatSurumu,
    required List<Kalem> kalemler,
    required FiyatAyarlari ayarlar,
    required TeklifEkleri ekler,
  }) {
    final s = teklifHesapla(kalemler, ayarlar, ekler);
    // Kalemleri JSON gidiş-dönüşüyle kopyala: kayıt sonradan değişmesin.
    final kj = (jsonDecode(jsonEncode([for (final k in kalemler) k.toJson()])) as List).cast<Map<String, dynamic>>();
    return TeklifKaydi(
      no: no,
      revizyon: revizyon,
      tarih: tarih,
      musteriAdi: musteriAdi,
      musteriTelefon: musteriTelefon,
      projeId: projeId,
      projeAd: projeAd,
      kuralSurumu: hesapKuralSurumu,
      fiyatSurumu: fiyatSurumu,
      // Yalnız kullanılan seriler saklanır; kayıt gereksiz büyümez.
      ayarlarJson: ayarlar.kopya(seriler: [for (final x in ayarlar.seriler) if (kalemler.any((k) => k.seriId == x.id)) x]).encode(),
      kalemlerJson: kj,
      ekler: ekler,
      satirlar: [
        for (var i = 0; i < kalemler.length; i++)
          KayitSatiri(
            baslik: '${kalemler[i].etiket} · ${kalemler[i].urun.ad}',
            olcu: '${kalemler[i].enMm}×${kalemler[i].boyMm} mm · ${kalemler[i].adet} adet',
            netKurus: s.kalemler[i].netKurus,
            dokum: [for (final r in s.kalemler[i].satirlar) (r.ad, r.kurus)],
          ),
      ],
      kalemToplami: s.kalemToplami,
      iskonto: s.iskonto,
      nakliye: s.nakliye,
      ekMaliyet: s.ekMaliyet,
      araToplam: s.araToplam,
      kdv: s.kdv,
      paraBirimi: ayarlar.paraBirimi.kod,
    );
  }

  Map<String, Object> toJson() => {
        'no': no,
        'revizyon': revizyon,
        'tarih': tarih.toIso8601String(),
        'musteriAdi': musteriAdi,
        'musteriTelefon': musteriTelefon,
        'projeId': projeId,
        'projeAd': projeAd,
        'kuralSurumu': kuralSurumu,
        'fiyatSurumu': fiyatSurumu,
        'ayarlarJson': ayarlarJson,
        'kalemlerJson': kalemlerJson,
        'ekler': ekler.toJson(),
        'satirlar': [for (final s in satirlar) s.toJson()],
        'kalemToplami': kalemToplami,
        'iskonto': iskonto,
        'nakliye': nakliye,
        'ekMaliyet': ekMaliyet,
        'araToplam': araToplam,
        'kdv': kdv,
        'paraBirimi': paraBirimi,
      };

  static TeklifKaydi fromJson(Map<String, dynamic> j) => TeklifKaydi(
        no: j['no'] as String,
        revizyon: j['revizyon'] as int,
        tarih: DateTime.parse(j['tarih'] as String),
        musteriAdi: j['musteriAdi'] as String? ?? '',
        musteriTelefon: j['musteriTelefon'] as String? ?? '',
        projeId: j['projeId'] as String? ?? '',
        projeAd: j['projeAd'] as String? ?? '',
        kuralSurumu: j['kuralSurumu'] as int,
        fiyatSurumu: j['fiyatSurumu'] as int,
        ayarlarJson: j['ayarlarJson'] as String,
        kalemlerJson: (j['kalemlerJson'] as List).cast<Map<String, dynamic>>(),
        ekler: TeklifEkleri.fromJson(j['ekler'] as Map<String, dynamic>?),
        satirlar: [for (final s in (j['satirlar'] as List).cast<Map<String, dynamic>>()) KayitSatiri.fromJson(s)],
        kalemToplami: j['kalemToplami'] as int,
        iskonto: j['iskonto'] as int,
        nakliye: j['nakliye'] as int,
        ekMaliyet: j['ekMaliyet'] as int,
        araToplam: j['araToplam'] as int,
        kdv: j['kdv'] as int,
        paraBirimi: j['paraBirimi'] as String,
      );
}
