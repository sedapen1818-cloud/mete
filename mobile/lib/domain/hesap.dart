import 'dart:math';

import 'ayarlar.dart';
export 'kesim.dart' show KesimSonucu;
import 'izgara.dart';
import 'katalog.dart';
import 'kesim.dart';
import 'para.dart';

/// Teklifteki bir kalem (poz).
class Kalem {
  Kalem({
    required this.id,
    required this.urun,
    required this.etiket,
    required this.enMm,
    required this.boyMm,
    required this.adet,
    required this.secimler,
    this.ralKodu = '',
    this.ozelFiyatKurus,
    this.seriId,
    this.seriAd,
    this.arkaDuvarMm,
    this.arkaUcgenMm,
    this.dikeyKayit = 0,
    this.yatayKayit = 0,
    this.dikeyOlculer = const [],
    this.yatayOlculer = const [],
    this.aciDerece,
    this.en2Mm,
    this.en3Mm,
    this.camAdedi,
    this.onYukMm,
    this.altSabitMm,
    this.ustSabitMm,
    this.ortaKayitMm,
    this.kanatBolmeleri = const [],
    this.kanatTipleri = const {},
    this.eksikDikey = const [],
    this.eksikYatay = const [],
    this.sagBoyMm,
    this.kirikEnMm,
    this.kirikBoyMm,
  });

  final String id;
  final Urun urun;
  final String etiket;
  final int enMm;
  final int boyMm;
  final int adet;

  /// Grup adı → seçilen seçenek indeksi.
  final Map<String, int> secimler;

  /// Renk 'RAL (özel kod)' ise girilen kod, ör. RAL 7016.
  final String ralKodu;

  /// Özel fiyatlı seçimlerde (ör. demir kepenk) ustanın girdiği
  /// adet başı malzeme fiyatı.
  final int? ozelFiyatKurus;

  /// Yöneticinin eklediği profil serisi; fiyatı ve ağırlığı ayarlardan bulunur.
  /// Ad, teklif metninde görünmesi için saklanır.
  final String? seriId;
  final String? seriAd;

  /// Kış bahçesi (KNN112): arka duvar yüksekliği ve arka üçgen (boşsa Excel varsayılanı).
  final int? arkaDuvarMm;
  final int? arkaUcgenMm;

  /// Orta kayıt sayıları (sınırsız). Ölçüler boşsa eşit aralıklı (standart).
  final int dikeyKayit;
  final int yatayKayit;

  /// Dikey kayıtlar soldan, yatay kayıtlar üstten (mm). Eksikler eşit aralıkla tamamlanır.
  final List<int> dikeyOlculer;
  final List<int> yatayOlculer;

  /// Açılır kanadın konduğu bölmeler (soldan sağa, üstten alta sıra no). Boşsa sol alt.
  final List<int> kanatBolmeleri;

  /// Bölme no → kanat adı; yalnız 'Kanat' seçiminden farklı olan bölmeler.
  /// Fiyat 'Kanat' seçiminden hesaplanır.
  final Map<int, String> kanatTipleri;

  /// Yarım kayıtların geçmediği bölmeler (bkz. [Izgara]).
  final List<Eksik> eksikDikey;
  final List<Eksik> eksikYatay;

  late final Izgara izgara = Izgara(dikeyKayit, yatayKayit, eksikDikey, eksikYatay);

  /// Bölmedeki kanadın adı.
  String kanatAdi(int i) =>
      kanatTipleri.entries.where((e) => e.key >= 0 && e.key < bolmeSayisi && izgara.temsilci(e.key) == izgara.temsilci(i)).firstOrNull?.value ?? secimAdi('Kanat', '');

  int get sutunSayisi => dikeyKayit + 1;
  int get satirSayisi => yatayKayit + 1;
  int get bolmeSayisi => sutunSayisi * satirSayisi;

  List<int> get kanatlar {
    final v = {for (final i in kanatBolmeleri) if (i >= 0 && i < bolmeSayisi) izgara.temsilci(i)};
    return v.isEmpty ? [izgara.temsilci((satirSayisi - 1) * sutunSayisi)] : v.toList();
  }

  /// Bölmenin mm cinsinden sınırları (sol, üst, sağ, alt).
  (double, double, double, double) bolme(int i) {
    final xs = [0.0, ...dikeyKonumlar, enMm.toDouble()];
    final ys = [0.0, ...yatayKonumlar, boyMm.toDouble()];
    final (c0, r0, c1, r1) = izgara.bolge(i);
    return (xs[c0], ys[r0], xs[c1 + 1], ys[r1 + 1]);
  }

  /// Çizilecek kayıt parçaları (mm): (konum, başlangıç, bitiş).
  List<(double, double, double)> kayitParcalari(bool dikey) {
    final k = dikey ? dikeyKonumlar : yatayKonumlar;
    final s = dikey ? [0.0, ...yatayKonumlar, boyMm.toDouble()] : [0.0, ...dikeyKonumlar, enMm.toDouble()];
    return [for (var i = 0; i < k.length; i++) for (final b in izgara.parcalar(dikey, i)) (k[i], s[b], s[b + 1])];
  }

  /// Kayıtların toplam boyu, tam boy kayıt cinsinden (yarım kayıt 0–1 arası sayılır).
  double _kayitAdedi(bool dikey) {
    final n = dikey ? dikeyKayit : yatayKayit;
    if ((dikey ? izgara.eksikDikey : izgara.eksikYatay).isEmpty) return n.toDouble();
    return kayitParcalari(dikey).fold(0.0, (a, p) => a + p.$3 - p.$2) / (dikey ? boyMm : enMm);
  }

  /// mm konumundaki bölmenin sıra numarası.
  int bolmeBul(double x, double y) {
    final sut = dikeyKonumlar.where((v) => v < x).length;
    final sat = yatayKonumlar.where((v) => v < y).length;
    return izgara.temsilci(sat * sutunSayisi + sut);
  }

  /// Açılı (köşe) doğrama: köşe açısı ve ikinci kolun eni.
  final int? aciDerece;
  final int? en2Mm;

  /// Cam balkon: U balkonda 3. cephe eni ve kullanıcının girdiği cam adedi.
  final int? en3Mm;
  final int? camAdedi;

  /// Kış bahçesi: ön (düşük) taraf yüksekliği; arka yükseklik arkaDuvarMm.
  final int? onYukMm;

  /// Kış bahçesinde şablona göre açık (doldurulabilir) cepheler.
  List<String> get kisAcikCepheler {
    final t = secimAdi('Şablon', '');
    if (t.startsWith('Pergola')) return const [];
    if (t.startsWith('4')) return const ['Ön cephe', 'Sol cephe', 'Sağ cephe', 'Arka cephe'];
    if (t.startsWith('2')) return const ['Ön cephe', 'Sağ cephe'];
    if (t.startsWith('1')) return const ['Ön cephe'];
    return const ['Ön cephe', 'Sol cephe', 'Sağ cephe'];
  }

  int get onYuk => onYukMm ?? 2200;
  int get arkaYuk => arkaDuvarMm ?? 2800;

  /// Cam balkon: alt/üst sabit doğrama yüksekliği ve orta kayıt yüksekliği (alttan, mm).
  final int? altSabitMm, ustSabitMm, ortaKayitMm;

  /// Cam balkon cephe sayısı: Düz 1, L 2, U 3.
  int get cepheSayisi {
    final t = secimAdi('Tasarım', 'Düz');
    return t.startsWith('L') ? 2 : t.startsWith('U') ? 3 : 1;
  }

  /// Cam balkon cephe enleri (mm).
  List<int> get cepheler => [enMm, if (cepheSayisi > 1) en2Mm ?? 0, if (cepheSayisi > 2) en3Mm ?? 0];

  /// Eğimli (trapez) doğrama: boyMm sol yükseklik, sagBoyMm sağ yükseklik.
  final int? sagBoyMm;
  bool get egimliMi => urun.gruplar.any((g) => g.ad == 'Form' && secim(g).ad.startsWith('Eğimli'));
  /// Kırık köşe: kesilen köşenin yatay ve dikey ölçüsü (boşsa 300 mm).
  final int? kirikEnMm;
  final int? kirikBoyMm;
  /// 0 yok, 1 sol üst, 2 sağ üst, 3 iki üst köşe.
  int get kirikKose {
    final f = urun.gruplar.where((g) => g.ad == 'Form').map((g) => secim(g).ad).firstOrNull ?? '';
    return f.startsWith('Kırık köşe (sol') ? 1 : f.startsWith('Kırık köşe (sağ') ? 2 : f.startsWith('Kırık köşe (iki') ? 3 : 0;
  }
  double get kirikEn => kirikKose == 0 ? 0 : (kirikEnMm ?? 300).clamp(0, kirikKose == 3 ? enMm / 2 : enMm).toDouble();
  double get kirikBoy => kirikKose == 0 ? 0 : (kirikBoyMm ?? 300).clamp(0, boyMm).toDouble();

  int get sagBoy => egimliMi ? (sagBoyMm ?? boyMm) : boyMm;

  bool get aciliMi => urun.gruplar.any((g) => g.ad == 'Form' && secim(g).ad.startsWith('Açılı'));

  /// Fiyatta kullanılan toplam en (açılıda iki kol).
  int get toplamEnMm => cepheSayisi > 1 ? cepheler.fold(0, (a, b) => a + b) : enMm + (aciliMi ? (en2Mm ?? 0) : 0);

  String secimAdi(String ad, String yoksa) => urun.gruplar.where((g) => g.ad == ad).map((g) => secim(g).ad).firstOrNull ?? yoksa;
  String _grup(String ad) => urun.gruplar.where((g) => g.ad == ad).map((g) => secim(g).ad).firstOrNull ?? 'Yok';
  String get sineklikTipi => _grup('Sineklik');
  String get zipTipi => _grup('Zip perde');

  /// Kanat (ilk açılır bölme) ölçüsü: soldan ilk dikey kayda, alttan son yatay kayda kadar.
  /// VARSAYIM: sineklik ölçüsü kanat bölmesi ölçüsüdür.
  (double, double) get kanatOlcusu {
    final (l, t, r, b) = bolme(kanatlar.first);
    return (r - l, b - t);
  }

  List<double> get dikeyKonumlar => _konumlar(dikeyKayit, dikeyOlculer, enMm.toDouble());
  List<double> get yatayKonumlar => _konumlar(yatayKayit, yatayOlculer, boyMm.toDouble());

  bool get knnMi => kalemKesim(this)?.sistem.startsWith('KNN') ?? false;

  /// Seksiyonel kapı panel sayısı (610 mm panel yüksekliği, VARSAYIM).
  int get panelSayisi => (boyMm / 610).ceil();

  bool get ozelFiyatli => urun.gruplar.any((g) => secim(g).ad.contains('özel fiyat'));

  Secenek secim(SecenekGrubu g) {
    final i = secimler[g.ad] ?? 0;
    return g.secenekler[i.clamp(0, g.secenekler.length - 1)];
  }

  String get ozet => [
        for (final g in urun.gruplar)
          if (seriAd != null && g.ad == 'Marka') 'Yok' else if (seriAd != null && g.ad == 'Seri') seriAd! else if (g.ad == 'Kanat' && kanatTipleri.isNotEmpty) {for (final i in kanatlar) kanatAdi(i)}.join(' + ') else secim(g).ad,
      ].where((s) => s != 'Yok').map((s) => s == 'RAL (özel kod)' ? ralEtiketi : s).join(' · ');

  /// Müşteriye giden teklifteki detay satırları: (ad, değer). 'Yok' olanlar yazılmaz.
  /// Marka ekranda seçtirilmediği için yazılmaz; seçilmemiş marka teklife geçmesin.
  List<(String, String)> get detaylar {
    String mm(Iterable<num> v) => '${v.map((x) => x.round()).join(' / ')} mm';
    final kis = urun.id == 'kis_bahcesi';
    final sabit = secimAdi('Sabit doğrama', 'Yok').toLowerCase();
    return [
      if (urun.olcuTipi == OlcuTipi.dogrusal)
        ('Uzunluk', mm([enMm]))
      else if (kis) ...[
        ('Genişlik × derinlik', '$enMm × $boyMm mm'),
        ('Ön / arka yükseklik', mm([onYuk, arkaYuk])),
      ] else ...[
        if (cepheSayisi > 1) ('Cephe enleri', mm(cepheler)) else ('En', mm([enMm])),
        if (egimliMi) ('Sol / sağ yükseklik', mm([boyMm, sagBoy])) else ('Boy', mm([boyMm])),
      ],
      ('Adet', '$adet'),
      if (aciliMi) ('Köşe açısı / 2. kol', '${aciDerece ?? 90}° / ${en2Mm ?? 0} mm'),
      if (kirikKose != 0) ('Kırık köşe', '${kirikEn.round()} × ${kirikBoy.round()} mm'),
      if (dikeyKayit > 0) ('Dikey kayıt (soldan)', mm(dikeyKonumlar)),
      if (yatayKayit > 0) ('Yatay kayıt (üstten)', mm(yatayKonumlar)),
      if (sabit.contains('altta')) ('Alt sabit yükseklik', mm([altSabitMm ?? 400])),
      if (sabit.contains('üstte')) ('Üst sabit yükseklik', mm([ustSabitMm ?? 400])),
      if (!kis && secimAdi('Orta kayıt', 'Yok') == 'Var') ('Orta kayıt (alttan)', mm([ortaKayitMm ?? 1000])),
      for (final g in urun.gruplar)
        if (g.ad != 'Marka' && (!kis || !g.ad.endsWith(' cephe') || kisAcikCepheler.contains(g.ad)))
          if (switch (g.ad) {
            'Seri' => seriAd ?? secim(g).ad,
            'Kanat' when kanatTipleri.isNotEmpty => {for (final i in kanatlar) kanatAdi(i)}.join(' + '),
            _ => secim(g).ad == 'RAL (özel kod)' ? ralEtiketi : secim(g).ad,
          }
              case final d when d != 'Yok')
            (g.ad, d),
    ];
  }

  /// Doğramada malzeme alüminyum mu (Sistem / Tip seçiminden)?
  bool get aluminyumMu => aluminyumSecili(urun, secimler);

  String get ralEtiketi => ralKodu.trim().isEmpty ? 'RAL' : 'RAL ${ralKodu.trim()}';

  Map<String, Object> toJson() => {
        'id': id,
        'urun': urun.id,
        'etiket': etiket,
        'enMm': enMm,
        'boyMm': boyMm,
        'adet': adet,
        'secimler': secimler,
        'ralKodu': ralKodu,
        'ozelFiyatKurus': ?ozelFiyatKurus,
        'seriId': ?seriId,
        'seriAd': ?seriAd,
        'arkaDuvarMm': ?arkaDuvarMm,
        'arkaUcgenMm': ?arkaUcgenMm,
        'dikeyKayit': dikeyKayit,
        'yatayKayit': yatayKayit,
        'dikeyOlculer': dikeyOlculer,
        'yatayOlculer': yatayOlculer,
        'aciDerece': ?aciDerece,
        'en2Mm': ?en2Mm,
        'en3Mm': ?en3Mm,
        'camAdedi': ?camAdedi,
        'onYukMm': ?onYukMm,
        'altSabitMm': ?altSabitMm,
        'ustSabitMm': ?ustSabitMm,
        'ortaKayitMm': ?ortaKayitMm,
        'kanatBolmeleri': kanatBolmeleri,
        if (kanatTipleri.isNotEmpty) 'kanatTipleri': {for (final e in kanatTipleri.entries) '${e.key}': e.value},
        if (eksikDikey.isNotEmpty) 'eksikDikey': [for (final e in eksikDikey) [e.$1, e.$2]],
        if (eksikYatay.isNotEmpty) 'eksikYatay': [for (final e in eksikYatay) [e.$1, e.$2]],
        'sagBoyMm': ?sagBoyMm,
        'kirikEnMm': ?kirikEnMm,
        'kirikBoyMm': ?kirikBoyMm,
      };

  static Kalem? fromJson(Map<String, dynamic> j) {
    final u = tumUrunler[j['urun']];
    if (u == null) return null;
    List<Eksik> eksik(String ad) => [
          if (j[ad] case final List l)
            for (final e in l) if (e case [final int a, final int b]) (a, b),
        ];
    return Kalem(
      id: j['id'] as String,
      urun: u,
      etiket: j['etiket'] as String,
      enMm: j['enMm'] as int,
      boyMm: j['boyMm'] as int,
      adet: j['adet'] as int,
      secimler: (j['secimler'] as Map).map((k, v) => MapEntry(k as String, v as int)),
      ralKodu: j['ralKodu'] is String ? j['ralKodu'] as String : '',
      ozelFiyatKurus: j['ozelFiyatKurus'] is int ? j['ozelFiyatKurus'] as int : null,
      seriId: j['seriId'] is String ? j['seriId'] as String : null,
      seriAd: j['seriAd'] is String ? j['seriAd'] as String : null,
      arkaDuvarMm: j['arkaDuvarMm'] is int ? j['arkaDuvarMm'] as int : null,
      arkaUcgenMm: j['arkaUcgenMm'] is int ? j['arkaUcgenMm'] as int : null,
      dikeyKayit: j['dikeyKayit'] is int ? j['dikeyKayit'] as int : 0,
      yatayKayit: j['yatayKayit'] is int ? j['yatayKayit'] as int : 0,
      dikeyOlculer: j['dikeyOlculer'] is List ? [for (final v in j['dikeyOlculer'] as List) if (v is int) v] : const [],
      yatayOlculer: j['yatayOlculer'] is List ? [for (final v in j['yatayOlculer'] as List) if (v is int) v] : const [],
      aciDerece: j['aciDerece'] is int ? j['aciDerece'] as int : null,
      en2Mm: j['en2Mm'] is int ? j['en2Mm'] as int : null,
      en3Mm: j['en3Mm'] is int ? j['en3Mm'] as int : null,
      camAdedi: j['camAdedi'] is int ? j['camAdedi'] as int : null,
      onYukMm: j['onYukMm'] is int ? j['onYukMm'] as int : null,
      altSabitMm: j['altSabitMm'] is int ? j['altSabitMm'] as int : null,
      ustSabitMm: j['ustSabitMm'] is int ? j['ustSabitMm'] as int : null,
      ortaKayitMm: j['ortaKayitMm'] is int ? j['ortaKayitMm'] as int : null,
      sagBoyMm: j['sagBoyMm'] is int ? j['sagBoyMm'] as int : null,
      kirikEnMm: j['kirikEnMm'] is int ? j['kirikEnMm'] as int : null,
      kirikBoyMm: j['kirikBoyMm'] is int ? j['kirikBoyMm'] as int : null,
      kanatBolmeleri: j['kanatBolmeleri'] is List ? [for (final v in j['kanatBolmeleri'] as List) if (v is int) v] : const [],
      kanatTipleri: {
        if (j['kanatTipleri'] case final Map m)
          for (final e in m.entries)
            if ((int.tryParse('${e.key}'), e.value) case (final int b, final String ad)) b: ad,
      },
      eksikDikey: eksik('eksikDikey'),
      eksikYatay: eksik('eksikYatay'),
    );
  }
}

/// Seçimlere göre doğramanın malzemesi alüminyum mu?
bool aluminyumSecili(Urun urun, Map<String, int> secimler) => urun.gruplar
    .where((g) => g.ad == 'Sistem' || g.ad == 'Tip')
    .any((g) => g.secenekler[(secimler[g.ad] ?? 0).clamp(0, g.secenekler.length - 1)].ad.startsWith('Alüminyum'));

final Map<String, Urun> tumUrunler = {
  for (final p in projeTurleri)
    for (final u in p.urunler) ...{
      u.id: u,
      for (final a in u.altUrunler) a.id: a,
    },
  // Menüden kaldırılan ama eski tekliflerde kayıtlı olabilecek ürün.
  kapi.id: kapi,
};

/// Kış bahçesinde en = cephe, boy = açılım; arka duvar girilmezse 2800 mm (Excel varsayılanı).
const knnArkaDuvarMm = 2800.0;

/// Seçili Excel kesim programına göre kesim listesi (yoksa null).
/// L/U balkonda ilk cephenin listesidir; hepsi için [kalemKesimler].
KesimSonucu? kalemKesim(Kalem k) => _cepheKesim(k, k.enMm);

/// Her cephenin kendi kesim listesi. Kesim programı yoksa boştur.
List<KesimSonucu> kalemKesimler(Kalem k) => [for (final en in k.cepheler) ?_cepheKesim(k, en)];

KesimSonucu? _cepheKesim(Kalem k, int enMm) {
  final g = k.urun.gruplar.where((g) => g.ad == 'Kesim programı').firstOrNull;
  if (g == null) return null;
  final w = enMm.toDouble(), h = k.boyMm.toDouble(), n = k.adet;
  return switch (k.secim(g).ad) {
    'Lotus giyotin 22 mm' || 'Normal · Lotus 22 mm' => lotusGiyotin22(w, h, n),
    'Giyotin 24 mm zincirli' || 'Normal · 24 mm zincirli' => giyotin24(w, h, zincirli: true, n: n),
    'Giyotin 24 mm kayışlı' || 'Normal · 24 mm kayışlı' => giyotin24(w, h, zincirli: false, n: n),
    'Silinebilir giyotin 24 mm' || 'Silinebilir · 24 mm' => silinebilirGiyotin(w, h, n),
    "3'lü ısıcamlı sürme" => isicamliSurme(w, h, ray: 3, n: n),
    "5'li ısıcamlı sürme" => isicamliSurme(w, h, ray: 5, n: n),
    'KNN112 düz oluk' => knn112(w, h, (k.arkaDuvarMm ?? knnArkaDuvarMm).toDouble(), arkaUcgen: k.arkaUcgenMm?.toDouble(), oval: false, ayak: knnAyak(w), bolme: knnBolme(w), n: n),
    'KNN112 oval oluk' => knn112(w, h, (k.arkaDuvarMm ?? knnArkaDuvarMm).toDouble(), arkaUcgen: k.arkaUcgenMm?.toDouble(), oval: true, ayak: knnAyak(w), bolme: knnBolme(w), n: n),
    _ => null,
  };
}

/// n kayıt için konumlar: girilen ölçüler önce, kalanlar eşit aralık (standart ortalama).
List<double> _konumlar(int n, List<int> olculer, double boyut) => [
      for (var i = 0; i < n; i++)
        if (i < olculer.length && olculer[i] > 0 && olculer[i] < boyut) olculer[i].toDouble() else boyut * (i + 1) / (n + 1),
    ];

class Satir {
  const Satir(this.ad, this.kurus, [this.detay = '']);
  final String ad;
  final int kurus;
  final String detay;
}

class KalemSonucu {
  const KalemSonucu({required this.satirlar, required this.netKurus, required this.aciklama});
  final List<Satir> satirlar;

  /// Kâr dahil, KDV hariç.
  final int netKurus;
  final String aciklama;
}

/// Teklif düzeyinde iskonto ve ek maliyet (KDV hariç, kuruş).
/// İskonto kalem toplamına (kâr dahil) uygulanır; nakliye ve ek maliyete uygulanmaz.
class TeklifEkleri {
  const TeklifEkleri({this.iskontoPct = 0, this.iskontoKurus = 0, this.ekMaliyetKurus = 0, this.ekMaliyetAciklama = ''});
  final double iskontoPct;
  final int iskontoKurus;
  final int ekMaliyetKurus;
  final String ekMaliyetAciklama;

  bool get iskontoVar => iskontoPct > 0 || iskontoKurus > 0;

  Map<String, Object> toJson() => {
        'iskontoPct': iskontoPct,
        'iskontoKurus': iskontoKurus,
        'ekMaliyetKurus': ekMaliyetKurus,
        'ekMaliyetAciklama': ekMaliyetAciklama,
      };

  static TeklifEkleri fromJson(Map<String, dynamic>? j) => j == null
      ? const TeklifEkleri()
      : TeklifEkleri(
          iskontoPct: (j['iskontoPct'] as num?)?.toDouble() ?? 0,
          iskontoKurus: (j['iskontoKurus'] as num?)?.toInt() ?? 0,
          ekMaliyetKurus: (j['ekMaliyetKurus'] as num?)?.toInt() ?? 0,
          ekMaliyetAciklama: j['ekMaliyetAciklama'] as String? ?? '',
        );
}

class TeklifSonucu {
  const TeklifSonucu({
    required this.kalemler,
    required this.araToplam,
    required this.kdv,
    this.kalemToplami = 0,
    this.iskonto = 0,
    this.nakliye = 0,
    this.ekMaliyet = 0,
  });
  final List<KalemSonucu> kalemler;

  /// Σ kalem net (kâr dahil, KDV hariç).
  final int kalemToplami;
  final int iskonto;
  final int nakliye;
  final int ekMaliyet;

  /// kalemToplami − iskonto + nakliye + ekMaliyet (KDV matrahı).
  final int araToplam;
  final int kdv;
  int get toplam => araToplam + kdv;
}

/// Ölçü sınırları (mm). Hata yoksa null döner.
String? olcuHatasi(OlcuTipi t, int? en, int? boy, int? adet) {
  if (en == null || en < 200 || en > 20000) return 'En 200–20000 mm olmalı';
  if (t != OlcuTipi.dogrusal && (boy == null || boy < 200 || boy > 8000)) {
    return 'Boy 200–8000 mm olmalı';
  }
  if (adet == null || adet < 1 || adet > 9999) return 'Adet 1–9999 olmalı';
  return null;
}

int _r(double x) => x.round();

String _grupAdi(Kalem k, String ad) => k.urun.gruplar.where((g) => g.ad == ad).map((g) => k.secim(g).ad).firstOrNull ?? 'Yok';

/// Kalemin ölçü miktarı: m² (min 1 m²/adet) veya metretül.
/// Doğramada mtül = çevre + orta kayıtlar; diğerlerinde mtül = en.
double miktar(Kalem k, Birim b) {
  final enM = k.toplamEnMm / 1000, boyM = k.boyMm / 1000;
  if (b == Birim.m2 && k.urun.olcuTipi == OlcuTipi.dogrusal) {
    // Boy girilmez; m² seçilirse 1 m yükseklik varsayılır.
    return k.enMm / 1000 * k.adet;
  }
  if (b == Birim.m2) {
    // Eğimli doğramada trapez alanı: en × (sol + sağ) / 2.
    final alan = (k.egimliMi ? enM * (boyM + k.sagBoy / 1000) / 2 : enM * boyM) - k.kirikEn * k.kirikBoy / 2e6 * (k.kirikKose == 3 ? 2 : 1);
    return (alan < 1 ? 1.0 : alan) * k.adet;
  }
  if (k.urun.olcuTipi != OlcuTipi.dograma) return enM * k.adet;
  final dikey = k._kayitAdedi(true), yatay = k._kayitAdedi(false);
  var m = 2 * (enM + boyM) + dikey * boyM + yatay * (k.enMm / 1000);
  if (k.egimliMi) {
    // Trapez çevre: alt + sol + sağ + eğimli üst kenar; dikey kayıtlar ortalama yükseklikte.
    final sag = k.sagBoy / 1000;
    final ust = sqrt(enM * enM + (boyM - sag) * (boyM - sag));
    m = enM + boyM + sag + ust + dikey * (boyM + sag) / 2 + yatay * (k.enMm / 1000);
  }
  if (k.kirikKose != 0) {
    // Kırık köşe: kesilen iki kenar yerine eğik kenar.
    final a = k.kirikEn / 1000, b = k.kirikBoy / 1000;
    m += (sqrt(a * a + b * b) - a - b) * (k.kirikKose == 3 ? 2 : 1);
  }
  // Açılı doğramada köşe birleşim dikmesi.
  if (k.aciliMi) m += boyM;
  return m * k.adet;
}

KalemSonucu kalemHesapla(Kalem k, FiyatAyarlari a) {
  var katsayi = 1.0;
  var camK = 1.0;
  var ek = 0;
  // Yöneticinin serisi kendi fiyatını taşır: hazır 'Seri' katsayısı ayrıca uygulanmaz.
  final seri = k.urun.olcuTipi == OlcuTipi.dograma ? a.seriBul(k.seriId, aluminyum: k.aluminyumMu) : null;
  for (final g in k.urun.gruplar) {
    final s = k.secim(g);
    if (seri == null || g.ad != 'Seri') katsayi *= a.katsayilar['${k.urun.id}|${g.ad}|${s.ad}'] ?? s.katsayi;
    camK *= s.camKatsayi;
    ek += s.ekKurus * k.adet;
  }
  final f = a.fiyat(k.urun);
  // Doğrusal ürünlerde (küpeşte, rüzgar kırıcı) boy yok: işçilik metre bazlı.
  final alan = k.urun.olcuTipi == OlcuTipi.dogrusal ? k.enMm / 1000 * k.adet : miktar(k, Birim.m2);
  final double mk;
  final int malzeme;
  final String mkStr;
  final String neden;
  final pb = a.paraBirimi;
  final kesim = kalemKesimler(k);
  if (kesim.isNotEmpty) {
    // Excel kesim programı: profil kg × alüminyum kg fiyatı + cam m² (fire dahil).
    // Sistem seçeneği katsayısı uygulanmaz, cam tipi katsayısı uygulanır.
    katsayi = 1.0;
    // L/U balkonda cephelerin toplamı (kural sürümü 2).
    mk = kesim.fold(0.0, (s, c) => s + c.toplamKg);
    final cm2 = kesim.fold(0.0, (s, c) => s + c.cam.m2);
    malzeme = _r(mk * a.aluKg) + _r(cm2 * a.camM2 * camK * (1 + a.camFirePct / 100));
    mkStr = '${mk.toStringAsFixed(2)} kg profil + ${cm2.toStringAsFixed(2)} m² cam';
    neden = '${kesim.first.sistem} kesim listesi${kesim.length > 1 ? ' (${kesim.length} cephe)' : ''}: ${mk.toStringAsFixed(2)} kg × ${paraYaz(a.aluKg, pb)}/kg alüminyum, ${cm2.toStringAsFixed(2)} m² cam (cam firesi %${_p(a.camFirePct)})';
  } else if (k.urun.olcuTipi == OlcuTipi.dograma) {
    // Doğrama: PVC ortak mtül fiyatı, alüminyum ortak kg fiyatı + cam m².
    mk = miktar(k, Birim.mtul);
    final cm2 = miktar(k, Birim.m2);
    final alu = k.aluminyumMu;
    final aluKg = seri?.kurus ?? a.aluKg, pvcMtul = seri?.kurus ?? a.pvcMtul;
    final kgM = seri != null && seri.gramM > 0 ? seri.gramM / 1000 : a.aluKgM;
    final seriNot = seri == null ? '' : ' (${seri.ad})';
    final profil = alu ? _r(mk * kgM * aluKg * katsayi) : _r(mk * pvcMtul * katsayi);
    // Cam: m² × temel fiyat × cam tipi katsayısı + cam firesi.
    final camNet = cm2 * a.camM2 * camK;
    malzeme = profil + _r(camNet * (1 + a.camFirePct / 100));
    mkStr = '${mk.toStringAsFixed(2)} mtül profil + ${cm2.toStringAsFixed(2)} m² cam';
    final camAd = k.urun.gruplar.where((g) => g.ad == 'Cam').map((g) => k.secim(g).ad).firstOrNull ?? 'cam';
    neden = alu
        ? '${mk.toStringAsFixed(2)} m × $kgM kg/m × ${paraYaz(aluKg, pb)}/kg alüminyum$seriNot, ${cm2.toStringAsFixed(2)} m² $camAd (cam firesi %${_p(a.camFirePct)})'
        : '${mk.toStringAsFixed(2)} mtül × ${paraYaz(pvcMtul, pb)} PVC$seriNot, ${cm2.toStringAsFixed(2)} m² $camAd (cam firesi %${_p(a.camFirePct)})';
  } else if (k.ozelFiyatli) {
    mk = k.adet.toDouble();
    malzeme = (k.ozelFiyatKurus ?? 0) * k.adet;
    mkStr = '${k.adet} adet özel fiyat';
    neden = 'Malzeme ustanın girdiği özel fiyattan (${paraYaz(k.ozelFiyatKurus ?? 0, pb)}/adet)';
  } else {
    mk = miktar(k, f.birim);
    malzeme = _r(mk * f.kurus * katsayi);
    mkStr = '${mk.toStringAsFixed(2)} ${f.birim.etiket}';
    neden = '$mkStr × ${paraYaz(f.kurus, pb)}/${f.birim.etiket}';
  }
  final kumandali = k.urun.gruplar.any((g) => k.secim(g).ad.contains('umandalı'));
  // Pencereye eklenen sineklik (kanat ölçüsünden) ve zip perde (doğrama ölçüsünden).
  var ekUrun = 0;
  final ekNot = <String>[];
  int ekFiyat(Urun u, double enMm, double boyMm, double kats) {
    final f = a.fiyat(u);
    final m2 = (enMm * boyMm / 1e6).clamp(1.0, double.infinity);
    final mt = 2 * (enMm + boyMm) / 1000;
    return _r((f.birim == Birim.m2 ? m2 : mt) * f.kurus * kats * k.adet);
  }
  if (k.sineklikTipi != 'Yok') {
    final (en, boy) = k.kanatOlcusu;
    ekUrun += ekFiyat(sineklik, en, boy, 1.0);
    ekNot.add('${k.sineklikTipi} sineklik ${en.round()}×${boy.round()} mm');
  }
  if (k.urun.id == 'kis_bahcesi') {
    // Kış bahçesi: açık cephelere seçilen sistemler kendi fiyatıyla eklenir.
    for (final ad in k.kisAcikCepheler) {
      final t = _grupAdi(k, ad);
      final u = switch (t) {
        'Giyotin' => giyotin,
        'Sürme' => surmeBalkon,
        'Katlanır cam balkon' => camBalkon,
        'Zip perde' => zipPerde,
        'Eğimli doğrama' || 'Sabit doğrama' || 'Kaldır-sür' => pencere,
        _ => null,
      };
      if (u == null) continue;
      final yan = ad == 'Sol cephe' || ad == 'Sağ cephe';
      final uz = (yan ? k.boyMm : k.enMm).toDouble();
      final h = ad == 'Ön cephe' ? k.onYuk.toDouble() : ad == 'Arka cephe' ? k.arkaYuk.toDouble() : (k.onYuk + k.arkaYuk) / 2;
      final f = a.fiyat(u);
      final kats = t == 'Kaldır-sür' ? 1.6 : t == 'Eğimli doğrama' ? 1.15 : t == 'Sabit doğrama' ? 0.85 : t == 'Zip perde' ? 1.35 : 1.0;
      final m = f.birim == Birim.m2 ? (uz * h / 1e6).clamp(1.0, double.infinity) : uz / 1000;
      ekUrun += _r(m * f.kurus * kats * k.adet);
      ekNot.add('${ad.toLowerCase()}: ${t.toLowerCase()} ${uz.round()}×${h.round()} mm');
    }
    // Yan cephede sistem varsa üstteki eğim üçgeni otomatik eğimli sabit doğrama.
    final egim = (k.arkaYuk - k.onYuk).toDouble();
    for (final ad in const ['Sol cephe', 'Sağ cephe']) {
      if (!k.kisAcikCepheler.contains(ad) || egim <= 0) continue;
      final t = _grupAdi(k, ad);
      if (t == 'Açık (boş)') continue;
      final f = a.fiyat(pencere);
      final m2 = (k.boyMm * egim / 2 / 1e6).clamp(0.5, double.infinity);
      ekUrun += _r((f.birim == Birim.m2 ? m2 : k.boyMm / 1000) * f.kurus * 1.15 * k.adet);
      ekNot.add('${ad.toLowerCase()} üstü eğimli sabit doğrama ${k.boyMm}×${egim.round()} mm');
    }
    // Kutu profil: 4 köşe + ön cephe ara bölmeler (panelden metre fiyatı).
    final araKutu = k.dikeyOlculer.where((x) => x > 0 && x < k.enMm).length;
    final kutuM = (2 * k.onYuk + 2 * k.arkaYuk + araKutu * k.onYuk) / 1000;
    ekUrun += _r(kutuM * a.sabit('kutu_profil_m') * k.adet);
    ekNot.add('kutu profil ${4 + araKutu} adet, ${kutuM.toStringAsFixed(1)} m');
    final kapiYeri = _grupAdi(k, 'Kapı yeri');
    if (kapiYeri != 'Yok') {
      final kt = _grupAdi(k, 'Kapı tipi');
      final kf = a.sabit(kt.contains('çift') ? 'kapi_cift' : kt.startsWith('Otomatik kayar') ? 'kapi_oto_kayar' : kt.startsWith('Otomatik') ? 'kapi_oto_carpma' : 'kapi_tek');
      ekUrun += kf * k.adet;
      ekNot.add('${kapiYeri.toLowerCase()} cephede ${kt.toLowerCase()}');
    }
  }
  final kepenkTipi = _grupAdi(k, 'Kepenk');
  if (kepenkTipi != 'Yok') {
    // Dükkan vitrini: kepenk doğrama ölçüsünde (en × boy), mikro delikli %10 pahalı, sac %15 ucuz.
    ekUrun += ekFiyat(kepenk, k.toplamEnMm.toDouble(), k.boyMm.toDouble(), kepenkTipi.startsWith('Mikro') ? 1.1 : kepenkTipi.startsWith('Sac') ? 0.85 : 1.0);
    ekNot.add('${kepenkTipi.toLowerCase()} ${k.toplamEnMm}×${k.boyMm} mm');
  }
  if (k.zipTipi != 'Yok') {
    ekUrun += ekFiyat(zipPerde, k.toplamEnMm.toDouble(), k.boyMm.toDouble(), k.zipTipi == 'Motorlu' ? 1.35 : 1.0);
    ekNot.add('${k.zipTipi.toLowerCase()} zip perde ${k.toplamEnMm}×${k.boyMm} mm');
  }
  final aks = a.aksesuarAdet * k.adet + ek + (kumandali ? a.kumandaFiyat * k.adet : 0) + ekUrun;
  final fire = yuzdeKurus(malzeme, a.firePct);
  final isc = _r(alan * a.iscilikM2);
  final mon = a.montajAdet * k.adet;
  final maliyet = malzeme + aks + fire + isc + mon;
  final kar = yuzdeKurus(maliyet, a.karPct);
  return KalemSonucu(
    satirlar: [
      Satir('Malzeme', malzeme, mkStr),
      Satir('Aksesuar ve ekler', aks, ekNot.join(', ')),
      Satir('Fire (%${_p(a.firePct)})', fire),
      Satir('İşçilik', isc),
      Satir('Montaj', mon),
      Satir('Kâr (%${_p(a.karPct)})', kar),
    ],
    netKurus: maliyet + kar,
    aciklama: '$neden'
        '${katsayi != 1.0 ? ', seçenek katsayısı ×${katsayi.toStringAsFixed(2)}' : ''}'
        '. Birim fiyatlar ve oranlar usta panelinden.',
  );
}

String _p(double x) => x == x.roundToDouble() ? x.toInt().toString() : x.toString();

/// Teklif hesabı. Sıra (calculation-spec.md): kalem toplamı → iskonto →
/// + nakliye → + ek maliyet = ara toplam → KDV → genel toplam.
TeklifSonucu teklifHesapla(List<Kalem> kalemler, FiyatAyarlari a, [TeklifEkleri e = const TeklifEkleri()]) {
  final ks = [for (final k in kalemler) kalemHesapla(k, a)];
  final kalemToplami = ks.fold<int>(0, (s, k) => s + k.netKurus);
  final iskonto = min(max(0, yuzdeKurus(kalemToplami, e.iskontoPct) + e.iskontoKurus), kalemToplami);
  final nakliye = kalemler.isEmpty ? 0 : a.nakliye;
  final ek = kalemler.isEmpty ? 0 : e.ekMaliyetKurus;
  final ara = kalemToplami - iskonto + nakliye + ek;
  return TeklifSonucu(
    kalemler: ks,
    kalemToplami: kalemToplami,
    iskonto: iskonto,
    nakliye: nakliye,
    ekMaliyet: ek,
    araToplam: ara,
    kdv: yuzdeKurus(ara, a.kdvPct),
  );
}

/// Tutarı (1/100 birim) seçili para biriminde yazar. Varsayılan TL.
String paraYaz(int kurus, [ParaBirimi p = ParaBirimi.tryTl]) {
  final neg = kurus < 0;
  final k = kurus.abs();
  final tam = (k ~/ 100).toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => p.binlik);
  final sayi = '${neg ? '-' : ''}$tam${p.ondalik}${(k % 100).toString().padLeft(2, '0')}';
  return p.onde ? '${p.sembol}$sayi' : '$sayi ${p.sembol}';
}

String tlYaz(int kurus) => paraYaz(kurus);
