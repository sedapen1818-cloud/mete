/// Ürün kataloğu: proje türleri, ürün grupları ve seçenek grupları.
///
/// Şimdilik koda gömülü örnek katalog. İleride firmalar kendi
/// kataloglarını (Excel) yükleyecek.
library;

/// Ürünün nasıl ölçüldüğü (varsayılan birim bundan gelir).
enum OlcuTipi {
  /// Pencere/kapı: en × boy, profil = çevre, cam = alan.
  dograma,

  /// Yüzey: kompozit, kepenk vb. m² bazlı.
  yuzey,

  /// Doğrusal: küpeşte vb. metre bazlı.
  dogrusal,

  /// Cam balkon/giyotin: en metre bazlı, cam = alan.
  camSistem,
}

class Secenek {
  const Secenek(this.ad, {this.katsayi = 1.0, this.ekKurus = 0, this.camKatsayi = 1.0});
  final String ad;

  /// Malzeme maliyetine çarpan (ör. alüminyum 1.35).
  final double katsayi;

  /// Adet başına sabit ek tutar (ör. motor, fotosel).
  final int ekKurus;

  /// Yalnız cam maliyetine çarpan (cam tipi seçenekleri).
  final double camKatsayi;
}

class SecenekGrubu {
  const SecenekGrubu(this.ad, this.secenekler);
  final String ad;
  final List<Secenek> secenekler;
}

class Urun {
  const Urun({
    required this.id,
    required this.ad,
    required this.aciklama,
    required this.olcuTipi,
    required this.gruplar,
    this.kanatSayisiGrubu,
    this.altUrunler = const [],
  });
  final String id;

  /// Doluysa bu bir menü kutusudur: dokununca alt ürünler listelenir.
  final List<Urun> altUrunler;
  final String ad;
  final String aciklama;
  final OlcuTipi olcuTipi;
  final List<SecenekGrubu> gruplar;

  /// Bu gruptaki seçim profil metresini artırır (kanat/orta kayıt).
  final String? kanatSayisiGrubu;
}

class ProjeTuru {
  const ProjeTuru(this.id, this.ad, this.aciklama, this.urunler);
  final String id;
  final String ad;
  final String aciklama;
  final List<Urun> urunler;
}

const _renk = SecenekGrubu('Renk', [
  Secenek('Beyaz'),
  Secenek('Antrasit', katsayi: 1.08),
  Secenek('Siyah', katsayi: 1.08),
  Secenek('Bronz', katsayi: 1.1),
  Secenek('RAL (özel kod)', katsayi: 1.12),
  Secenek('Tekstür (mat dokulu)', katsayi: 1.12),
  Secenek('Eloksal naturel', katsayi: 1.1),
  Secenek('Eloksal bronz', katsayi: 1.12),
  Secenek('Ahşap desen: Altın meşe', katsayi: 1.18),
  Secenek('Ahşap desen: Ceviz', katsayi: 1.18),
  Secenek('Ahşap desen: Maun', katsayi: 1.18),
  Secenek('Ahşap desen: Koyu meşe', katsayi: 1.18),
  Secenek('Ahşap desen: Antrasit ahşap', katsayi: 1.2),
]);

/// Profil markaları (kullanıcının listesi). Katsayılar örnek: 1.0.
/// Düşüm/kesit verileri katalog gelince seri bazında eklenecek.
const pvcMarkalari = ['Fıratpen', 'Pimapen', 'Rehau', 'Adopen', 'Egepen', 'Winsa'];
const aluMarkalari = ['Asaş', 'Saray', 'Okyanus', 'Asistal', 'Akpa', 'Kenan Metal'];

const _marka = SecenekGrubu('Marka', [
  Secenek('Fıratpen (PVC)'),
  Secenek('Pimapen (PVC)'),
  Secenek('Rehau (PVC)'),
  Secenek('Adopen (PVC)'),
  Secenek('Egepen (PVC)'),
  Secenek('Winsa (PVC)'),
  Secenek('Asaş (Alü)'),
  Secenek('Saray (Alü)'),
  Secenek('Okyanus (Alü)'),
  Secenek('Asistal (Alü)'),
  Secenek('Akpa (Alü)'),
  Secenek('Kenan Metal (Alü)'),
]);

/// VARSAYIM: seri tipleri ve katsayıları; gerçek seri adları kataloglardan.
const _seri = SecenekGrubu('Seri', [
  Secenek('Standart'),
  Secenek('Isı yalıtımlı', katsayi: 1.25),
  Secenek('Yalıtımsız', katsayi: 0.9),
]);

const _aluMarka = SecenekGrubu('Marka', [
  Secenek('Asaş'),
  Secenek('Saray'),
  Secenek('Okyanus'),
  Secenek('Asistal'),
  Secenek('Akpa'),
  Secenek('Kenan Metal'),
]);

/// Cam tipleri. Katsayılar panelde girilen temel cam m² fiyatına
/// (4+16+4 ısıcam) göre. VARSAYIM: piyasa ortalaması, usta değiştirebilir.
const _cam = SecenekGrubu('Cam', [
  Secenek('4+16+4 ısıcam'),
  Secenek('4+16+4 Low-E ısıcam', camKatsayi: 1.3),
  Secenek('4+16+4 temperli ısıcam', camKatsayi: 1.6),
  Secenek('4+20+4 ısıcam', camKatsayi: 1.05),
  Secenek('5+16+5 ısıcam', camKatsayi: 1.25),
  Secenek('6+16+6 temperli ısıcam', camKatsayi: 1.9),
  Secenek('4+16+4 Low-E + argon', camKatsayi: 1.45),
  Secenek('4+12+4+12+4 üçlü cam', camKatsayi: 1.7),
  Secenek('Jaluzili ısıcam (cam içi jaluzi)', camKatsayi: 2.6),
  Secenek('33.1 lamine + 16 + 4 ısıcam', camKatsayi: 1.8),
  Secenek('4 mm tek cam', camKatsayi: 0.45),
  Secenek('6 mm temperli', camKatsayi: 0.9),
  Secenek('8 mm temperli', camKatsayi: 1.15),
  Secenek('10 mm temperli', camKatsayi: 1.45),
  Secenek('4+4 lamine (8,38 mm)', camKatsayi: 1.1),
  Secenek('5+5 lamine (10,76 mm)', camKatsayi: 1.4),
  Secenek('6+6 temperli lamine', camKatsayi: 2.2),
]);

/// Cam rengi / görünümü (yalnız camı etkiler). VARSAYIM katsayılar.
const _camRengi = SecenekGrubu('Cam rengi', [
  Secenek('Şeffaf'),
  Secenek('Füme', camKatsayi: 1.15),
  Secenek('Bronz', camKatsayi: 1.15),
  Secenek('Mavi', camKatsayi: 1.15),
  Secenek('Yeşil', camKatsayi: 1.15),
  Secenek('Mat (asitli)', camKatsayi: 1.3),
  Secenek('Buzlu / desenli', camKatsayi: 1.2),
  Secenek('Reflekte', camKatsayi: 1.35),
]);

/// Dükkan vitrini / alüminyum doğrama: evdeki pencereden ayrı; seri, kapı ve kepenk seçenekli.
const vitrin = Urun(
  id: 'vitrin',
  ad: 'Vitrin / alüminyum doğrama',
  aciklama: 'Alüminyum seri · otomatik / fotoselli / alüminyum kapı · kepenk',
  olcuTipi: OlcuTipi.dograma,
  gruplar: [
    SecenekGrubu('Sistem', [
      Secenek('Alüminyum vitrin (yalıtımsız)'),
      Secenek('Alüminyum ısı yalıtımlı', katsayi: 1.25),
      Secenek('Alüminyum giydirme cephe görünümlü', katsayi: 1.4),
    ]),
    SecenekGrubu('Seri', [
      Secenek('Seri 45 (hafif)', katsayi: 0.9),
      Secenek('Seri 50'),
      Secenek('Seri 60 ısı yalıtımlı', katsayi: 1.15),
      Secenek('Seri 70 ısı yalıtımlı', katsayi: 1.25),
      Secenek('Seri 80 slim / minimal', katsayi: 1.4),
    ]),
    _aluMarka,
    SecenekGrubu('Form', [Secenek('Düz'), Secenek('Eğimli (trapez)', katsayi: 1.15), Secenek('Kırık köşe (sol üst)', katsayi: 1.15), Secenek('Kırık köşe (sağ üst)', katsayi: 1.15), Secenek('Kırık köşe (iki üst)', katsayi: 1.2)]),
    SecenekGrubu('Kanat', [
      Secenek('Sabit', katsayi: 0.85),
      Secenek('Açılır (sol menteşe)'),
      Secenek('Açılır (sağ menteşe)'),
      Secenek('Vasistas'),
      Secenek('Sürme', katsayi: 1.15),
      Secenek('Kapı (sol menteşe)', katsayi: 1.2),
      Secenek('Kapı (sağ menteşe)', katsayi: 1.2),
    ]),
    SecenekGrubu('Dükkan kapısı', [
      Secenek('Yok'),
      Secenek('Alüminyum kapı tek kanat', ekKurus: 900000),
      Secenek('Alüminyum kapı çift kanat', ekKurus: 1600000),
      Secenek('Fotoselli otomatik kayar kapı', ekKurus: 2800000),
      Secenek('Otomatik çarpma (menteşeli) kapı', ekKurus: 2200000),
    ]),
    _cam,
    _camRengi,
    SecenekGrubu('Kepenk', [
      Secenek('Yok'),
      Secenek('Alüminyum kepenk'),
      Secenek('Sac kepenk'),
      Secenek('Mikro delikli (vitrin) kepenk'),
    ]),
    SecenekGrubu('Pervaz', [
      Secenek('Yok'),
      Secenek('Tek sağ', katsayi: 1.01),
      Secenek('Tek sol', katsayi: 1.01),
      Secenek('3 taraf', katsayi: 1.03),
      Secenek('4 taraf', katsayi: 1.04),
    ]),
    SecenekGrubu('Zip perde', [Secenek('Yok'), Secenek('Motorlu')]),
    _renk,
  ],
);

const pencere = Urun(
  id: 'pencere',
  ad: 'Pencere',
  aciklama: 'PVC / alüminyum · panjur · küpeşte',
  olcuTipi: OlcuTipi.dograma,
  gruplar: [
    SecenekGrubu('Sistem', [Secenek('PVC'), Secenek('Alüminyum')]),
    SecenekGrubu('Form', [Secenek('Düz'), Secenek('Eğimli (trapez)', katsayi: 1.15), Secenek('Kırık köşe (sol üst)', katsayi: 1.15), Secenek('Kırık köşe (sağ üst)', katsayi: 1.15), Secenek('Kırık köşe (iki üst)', katsayi: 1.2)]),
    _marka,
    _seri,
    SecenekGrubu('Kanat', [
      Secenek('Açılır (sol menteşe)'),
      Secenek('Açılır (sağ menteşe)'),
      Secenek('Sabit', katsayi: 0.85),
      Secenek('Çift açılım (sol)', katsayi: 1.1),
      Secenek('Çift açılım (sağ)', katsayi: 1.1),
      Secenek('Vasistas', katsayi: 1.0),
      Secenek('Kapı (sol menteşe)', katsayi: 1.2),
      Secenek('Kapı (sağ menteşe)', katsayi: 1.2),
      Secenek('Lambiri dikey', katsayi: 0.9),
      Secenek('Lambiri yatay', katsayi: 0.9),
      Secenek('Sürme', katsayi: 1.15),
      Secenek('Sürgü (paralel sürme)', katsayi: 1.25),
      Secenek('Kaldır-sür', katsayi: 1.6, ekKurus: 800000),
    ]),
    _cam,
    _camRengi,
    SecenekGrubu('Panjur', [
      Secenek('Yok'),
      Secenek('Dış panjur', ekKurus: 250000),
      Secenek('Monoblok', ekKurus: 400000),
    ]),
    SecenekGrubu('Pervaz', [
      Secenek('Yok'),
      Secenek('Tek sağ', katsayi: 1.01),
      Secenek('Tek sol', katsayi: 1.01),
      Secenek('3 taraf', katsayi: 1.03),
      Secenek('4 taraf', katsayi: 1.04),
    ]),
    SecenekGrubu('Pervaz yüzü', [
      Secenek('Önlü (dış)'),
      Secenek('Arkalı (iç)'),
      Secenek('Arkalı önlü', katsayi: 1.03),
    ]),
    SecenekGrubu('Sineklik', [
      Secenek('Yok'),
      Secenek('Plise'),
      Secenek('Menteşeli'),
      Secenek('Sürme'),
      Secenek('Stor'),
    ]),
    SecenekGrubu('Zip perde', [Secenek('Yok'), Secenek('Motorlu')]),
    SecenekGrubu('Önüne küpeşte', [
      Secenek('Yok'),
      Secenek('Cam', ekKurus: 300000),
      Secenek('Çubuk', ekKurus: 200000),
    ]),
    _renk,
  ],
);

const kapi = Urun(
  id: 'kapi',
  ad: 'Kapı',
  aciklama: 'Balkon · giriş · fotoselli · cam kapı',
  olcuTipi: OlcuTipi.dograma,
  gruplar: [
    SecenekGrubu('Tip', [
      Secenek('PVC kapı'),
      Secenek('Alüminyum kapı'),
      Secenek('Alüminyum cam kapı (menteşeli)', katsayi: 1.2),
      Secenek('Alüminyum fotoselli', katsayi: 1.2, ekKurus: 3500000),
    ]),
    _marka,
    _seri,
    SecenekGrubu('Kanat', [
      Secenek('Tek kanat'),
      Secenek('Çift kanat', katsayi: 1.15),
      Secenek('Kaldır-sür', katsayi: 1.6, ekKurus: 800000),
      Secenek('Sürgü', katsayi: 1.25),
    ]),
    SecenekGrubu('Kilit', [
      Secenek('Standart kilit'),
      Secenek('Kilitsiz (iç kapı kolu)', katsayi: 0.97),
      Secenek('Çok noktalı kilit', ekKurus: 250000),
      Secenek('Elektronik / şifreli kilit', ekKurus: 900000),
      Secenek('Parmak izli kilit', ekKurus: 1400000),
    ]),
    _cam,
    _camRengi,
    _renk,
  ],
);

const _kumanda = SecenekGrubu('Kumanda', [
  Secenek('Yok'),
  Secenek('1 adet', ekKurus: 150000),
  Secenek('2 adet', ekKurus: 300000),
  Secenek('3 adet', ekKurus: 450000),
  Secenek('4 adet', ekKurus: 600000),
]);
const _zipEk = SecenekGrubu('Zip perde', [Secenek('Yok'), Secenek('Motorlu')]);

const _balkonForm = [
  SecenekGrubu('Tasarım', [Secenek('Düz'), Secenek('L balkon (2 cephe)'), Secenek('U balkon (3 cephe)')]),
  SecenekGrubu('Açılım', [Secenek('Sağa toplanır'), Secenek('Sola toplanır'), Secenek('İki yana toplanır')]),
  SecenekGrubu('Sabit doğrama', [Secenek('Yok'), Secenek('Altta', katsayi: 1.15), Secenek('Üstte', katsayi: 1.15), Secenek('Altta ve üstte', katsayi: 1.3)]),
  SecenekGrubu('Orta kayıt', [Secenek('Yok'), Secenek('Var', katsayi: 1.05)]),
  _zipEk,
];

const camBalkon = Urun(
  id: 'cam_balkon',
  ad: 'Katlanır cam balkon',
  aciklama: 'Katlanır · isicamsız / ısıcamlı',
  olcuTipi: OlcuTipi.camSistem,
  gruplar: [
    ..._balkonForm,
    SecenekGrubu('Cam', [
      Secenek('8 mm temperli'),
      Secenek('10 mm temperli', katsayi: 1.15),
      Secenek('Isıcamlı 4+12+4 temper', katsayi: 1.3),
      Secenek('Isıcamlı 4+16+4 temper', katsayi: 1.35),
      Secenek('Jaluzili ısıcam (cam içi jaluzi)', katsayi: 1.9),
      Secenek('Isıcamlı Low-E', katsayi: 1.4),
    ]),
    SecenekGrubu('Cam rengi', [
      Secenek('Şeffaf'),
      Secenek('Füme', katsayi: 1.05),
      Secenek('Bronz', katsayi: 1.05),
      Secenek('Mavi', katsayi: 1.05),
      Secenek('Yeşil', katsayi: 1.05),
      Secenek('Mat (asitli)', katsayi: 1.1),
      Secenek('Reflekte', katsayi: 1.12),
    ]),
    _renk,
  ],
);

const surmeBalkon = Urun(
  id: 'surme_balkon',
  ad: 'Sürme cam balkon',
  aciklama: "3'lü / 5'li ray ısıcamlı sürme",
  olcuTipi: OlcuTipi.camSistem,
  gruplar: [
    ..._balkonForm,
    SecenekGrubu('Kesim programı', [
      Secenek("3'lü ısıcamlı sürme"),
      Secenek("5'li ısıcamlı sürme"),
    ]),
    SecenekGrubu('Cam', [
      Secenek('8 mm temperli'),
      Secenek('10 mm temperli', katsayi: 1.15),
      Secenek('Isıcamlı 4+12+4 temper', katsayi: 1.3),
      Secenek('Isıcamlı 4+16+4 temper', katsayi: 1.35),
      Secenek('Jaluzili ısıcam (cam içi jaluzi)', katsayi: 1.9),
      Secenek('Isıcamlı Low-E', katsayi: 1.4),
    ]),
    SecenekGrubu('Cam rengi', [
      Secenek('Şeffaf'),
      Secenek('Füme', katsayi: 1.05),
      Secenek('Bronz', katsayi: 1.05),
      Secenek('Mavi', katsayi: 1.05),
      Secenek('Yeşil', katsayi: 1.05),
      Secenek('Mat (asitli)', katsayi: 1.1),
      Secenek('Reflekte', katsayi: 1.12),
    ]),
    _renk,
  ],
);

const giyotin = Urun(
  id: 'giyotin',
  ad: 'Giyotin cam',
  aciklama: 'Lotus 22 · zincirli / kayışlı 24 · silinebilir',
  olcuTipi: OlcuTipi.camSistem,
  gruplar: [
    SecenekGrubu('Kesim programı', [
      Secenek('Normal · Lotus 22 mm'),
      Secenek('Normal · 24 mm zincirli'),
      Secenek('Normal · 24 mm kayışlı'),
      Secenek('Silinebilir · 24 mm'),
    ]),
    SecenekGrubu('Tasarım', [Secenek('Düz'), Secenek('L balkon (2 cephe)'), Secenek('U balkon (3 cephe)')]),
    _kumanda,
    _zipEk,
    SecenekGrubu('Cam', [
      Secenek('8 mm temperli'),
      Secenek('10 mm temperli', katsayi: 1.15),
      Secenek('Isıcamlı 4+12+4 temper', katsayi: 1.3),
      Secenek('Isıcamlı 4+16+4 temper', katsayi: 1.35),
      Secenek('Jaluzili ısıcam (cam içi jaluzi)', katsayi: 1.9),
      Secenek('Isıcamlı Low-E', katsayi: 1.4),
    ]),
    SecenekGrubu('Cam rengi', [
      Secenek('Şeffaf'),
      Secenek('Füme', katsayi: 1.05),
      Secenek('Bronz', katsayi: 1.05),
      Secenek('Mavi', katsayi: 1.05),
      Secenek('Yeşil', katsayi: 1.05),
      Secenek('Mat (asitli)', katsayi: 1.1),
      Secenek('Reflekte', katsayi: 1.12),
    ]),
    _renk,
  ],
);

const camSistemleri = Urun(
  id: 'grp_cam',
  ad: 'Cam balkon',
  aciklama: 'Katlanır · sürme · giyotin',
  olcuTipi: OlcuTipi.camSistem,
  gruplar: [],
  altUrunler: [camBalkon, surmeBalkon, giyotin],
);

const kupeste = Urun(
  id: 'kupeste',
  ad: 'Küpeşte ve korkuluk',
  aciklama: 'Balkon · merdiven · bahçe · kafe önü',
  olcuTipi: OlcuTipi.dogrusal,
  gruplar: [
    SecenekGrubu('Kullanım', [
      Secenek('Balkon küpeştesi'),
      Secenek('Merdiven / basamak korkuluğu', katsayi: 1.15),
      Secenek('Bahçe korkuluğu'),
      Secenek('Kafe önü bölme', katsayi: 1.25),
    ]),
    SecenekGrubu('Dolgu', [
      Secenek('Cam 8+8 lamine temper', katsayi: 1.2),
      Secenek('Cam 10+10 lamine temper', katsayi: 1.4),
      Secenek('Cam 12+12 lamine temper', katsayi: 1.65),
      Secenek('Cam 10 mm temper', katsayi: 1.1),
      Secenek('Çubuk'),
      Secenek('Dolu panel', katsayi: 0.95),
    ]),
    SecenekGrubu('Cam rengi', [
      Secenek('Şeffaf'),
      Secenek('Füme', katsayi: 1.05),
      Secenek('Bronz', katsayi: 1.05),
      Secenek('Mat (asitli)', katsayi: 1.08),
    ]),
    SecenekGrubu('Alt baza', [
      Secenek('Yok (dikmeli)'),
      Secenek('Zemine gömme U baza', katsayi: 1.25),
      Secenek('Zemin üstü baza', katsayi: 1.2),
      Secenek('Yandan bağlantı baza', katsayi: 1.3),
      Secenek('Mini baza / kıskaç (spigot)', katsayi: 1.15),
    ]),
    SecenekGrubu('Üst küpeşte', [
      Secenek('Yuvarlak Ø50'),
      Secenek('Kare 40×40'),
      Secenek('U cam kanalı (kapak)'),
      Secenek('Ahşap görünümlü', katsayi: 1.1),
      Secenek('Yok', katsayi: 0.9),
    ]),
    _aluMarka,
    _renk,
  ],
);

/// Motor ve kontrol seçenekleri (Elegant Çelik kataloğundaki tork
/// sınıfları). Ek fiyatlar VARSAYIM; kumanda fiyatı panelden eklenir.
const _motor = SecenekGrubu('Motor', [
  Secenek('Manuel (yaylı)'),
  Secenek('70 seri 80 Nm', ekKurus: 650000),
  Secenek('70 seri 100 Nm', ekKurus: 750000),
  Secenek('70 seri 120 Nm', ekKurus: 850000),
  Secenek('70 seri 140 Nm', ekKurus: 950000),
  Secenek('70 seri 190 Nm', ekKurus: 1150000),
  Secenek('102 seri 230 Nm', ekKurus: 1500000),
  Secenek('102 seri 330 Nm', ekKurus: 1900000),
  Secenek('Endüstriyel zincirli 600 Nm', ekKurus: 3500000),
  Secenek('Endüstriyel zincirli 800 Nm', ekKurus: 4200000),
  Secenek('Endüstriyel zincirli 1000 Nm', ekKurus: 5000000),
  Secenek('Endüstriyel zincirli 1500 Nm', ekKurus: 6500000),
]);

const _motorMarka = SecenekGrubu('Motor markası', [
  Secenek('Standart / yerli'),
  Secenek('Somfy', ekKurus: 400000),
  Secenek('Nice', ekKurus: 300000),
  Secenek('Came', ekKurus: 300000),
]);

const _kontrol = SecenekGrubu('Kontrol', [
  Secenek('Butonlu'),
  Secenek('Kumandalı'),
  Secenek('Butonlu + kumandalı'),
  Secenek('Kumandalı + fotosel', ekKurus: 150000),
]);

const kepenk = Urun(
  id: 'kepenk',
  ad: 'Kepenk',
  aciklama: 'Alüminyum · sac · demir · motorlu',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [
    SecenekGrubu('Malzeme', [
      Secenek('Alüminyum lamel'),
      Secenek('Sac (galvaniz) panel', katsayi: 0.85),
      Secenek('Demir (özel fiyat)'),
    ]),
    SecenekGrubu('Lamel / panel', [
      Secenek('Alü 39 mm'),
      Secenek('Alü 45 mm', katsayi: 1.05),
      Secenek('Alü 55 mm', katsayi: 1.1),
      Secenek('Alü 77 mm poliüretan dolgulu', katsayi: 1.3),
      Secenek('Alü 77 mm içi boş', katsayi: 1.15),
      Secenek('Sac ST 55 bombeli (0,40–0,60 mm)'),
      Secenek('Sac ST 80 bombeli (0,60–1,00 mm)', katsayi: 1.15),
      Secenek('Sac ST 120 bombeli (0,60–1,20 mm)', katsayi: 1.25),
    ]),
    SecenekGrubu('Görünüm', [
      Secenek('Kapalı'),
      Secenek('Mikro delikli (vitrin)', katsayi: 1.1),
      Secenek('Pencereli panel', katsayi: 1.15),
    ]),
    SecenekGrubu('Kutu', [Secenek('Kutusuz'), Secenek('Ön ve arka kutu', ekKurus: 250000), Secenek('Monoblok', ekKurus: 450000)]),
    _motor,
    _motorMarka,
    _kontrol,
    _renk,
  ],
);

/// Seksiyonel garaj kapısı. Panel sayısı = yukarı yuvarla(boy / 610 mm).
const seksiyonelKapi = Urun(
  id: 'seksiyonel',
  ad: 'Seksiyonel garaj kapısı',
  aciklama: 'Standart · yüksek · giyotin yataklama',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [
    SecenekGrubu('Yataklama', [
      Secenek('Standart yataklama'),
      Secenek('Yüksek yataklama', katsayi: 1.1),
      Secenek('Giyotin (dikey) yataklama', katsayi: 1.2),
    ]),
    SecenekGrubu('Panel', [
      Secenek('40 mm poliüretan, çizgili'),
      Secenek('40 mm poliüretan, düz', katsayi: 1.05),
      Secenek('40 mm poliüretan, kaset', katsayi: 1.1),
      Secenek('Camlı / alüminyum çerçeve panel', katsayi: 1.4),
    ]),
    SecenekGrubu('Yaya kapısı', [Secenek('Yok'), Secenek('Var', ekKurus: 1200000)]),
    _motor,
    _motorMarka,
    _kontrol,
    _renk,
  ],
);

/// Her projeye eklenebilen otomatik geçiş sistemleri.
const otomatikGecis = Urun(
  id: 'otomatik_gecis',
  ad: 'Otomatik geçiş',
  aciklama: 'Garaj kapısı · kayar kapı · bariyer',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [
    SecenekGrubu('Sistem', [
      Secenek('Garaj kepengi', katsayi: 0.8),
      Secenek('Yana kayar bahçe kapısı motoru', katsayi: 0.6),
      Secenek('Fotoselli otomatik kayar cam kapı', katsayi: 1.3),
      Secenek('Bariyer (kollu, iniş-çıkış)', katsayi: 0.5),
      Secenek('Otopark giriş-çıkış bariyeri (kart / plaka okuma)', katsayi: 0.75),
      Secenek('Otopark yükselen babalar (bollard, iniş-çıkış)', katsayi: 0.9),
    ]),
    _motor,
    _motorMarka,
    _kontrol,
    _renk,
  ],
);

/// VARSAYIM: kompozit m² üzerinden; tabela ayrı sabit kalem.
const kompozit = Urun(
  id: 'kompozit',
  ad: 'Kompozit cephe',
  aciklama: 'Kaplama · tabela yeri · yazı türü',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [
    SecenekGrubu('Kaplama', [
      Secenek('Kompozit panel'),
      Secenek('Taş görünüm', katsayi: 1.25),
      Secenek('Ahşap desen', katsayi: 1.2),
    ]),
    SecenekGrubu('Tabela yeri', [
      Secenek('Yok'),
      Secenek('Kapı üstü', ekKurus: 500000),
      Secenek('Tüm cephe bandı', ekKurus: 1200000),
    ]),
    SecenekGrubu('Yazı türü', [
      Secenek('Yok'),
      Secenek('Folyo', ekKurus: 200000),
      Secenek('Kutu harf', ekKurus: 800000),
      Secenek('Işıklı kutu harf', ekKurus: 1500000),
    ]),
    _renk,
  ],
);

/// VARSAYIM: kış bahçesi için en çok istenen 3 hazır şablon.
/// Kış bahçesi cephe dolgu seçenekleri (her açık taraf için).
const kisCepheSecenekleri = [Secenek('Açık (boş)'), Secenek('Giyotin'), Secenek('Sürme'), Secenek('Kaldır-sür'), Secenek('Katlanır cam balkon'), Secenek('Zip perde'), Secenek('Eğimli doğrama'), Secenek('Sabit doğrama')];

const kisBahcesi = Urun(
  id: 'kis_bahcesi',
  ad: 'Kış bahçesi',
  aciklama: 'Şablon · çatı · eğim · yan sistemler',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [
    SecenekGrubu('Şablon', [
      Secenek('4 taraf açık (bağımsız)', katsayi: 1.15),
      Secenek('3 taraf açık (duvara bitişik)'),
      Secenek('2 taraf açık (köşe)', katsayi: 0.95),
      Secenek('1 taraf açık (iki duvar arası)', katsayi: 0.9),
      Secenek('Pergola Tip A: duvara yaslı', katsayi: 0.75),
      Secenek('Pergola Tip B: bağımsız', katsayi: 0.85),
      Secenek('Pergola Tip C: köşe (L)', katsayi: 1.1),
    ]),
    SecenekGrubu('Çatı', [
      Secenek('Cam çatı (bölmeli)'),
      Secenek('Otomatik tente', katsayi: 0.7),
      Secenek('Alüminyum bioklimatik', katsayi: 1.5),
      Secenek('Rolling roof (sürgülü cam çatı)', katsayi: 1.9),
      Secenek('Demir konstrüksiyon + sandviç panel (önde oluk)', katsayi: 0.8),
    ]),
    SecenekGrubu('Ön cephe', kisCepheSecenekleri),
    SecenekGrubu('Sol cephe', kisCepheSecenekleri),
    SecenekGrubu('Sağ cephe', kisCepheSecenekleri),
    SecenekGrubu('Arka cephe', kisCepheSecenekleri),
    SecenekGrubu('Kapı yeri', [Secenek('Yok'), Secenek('Ön'), Secenek('Sol'), Secenek('Sağ')]),
    SecenekGrubu('Kapı tipi', [
      Secenek('Alüminyum kapı tek kanat'),
      Secenek('Alüminyum kapı çift kanat'),
      Secenek('Otomatik kayar kapı (fotoselli)'),
      Secenek('Otomatik çarpma kapı'),
    ]),
    SecenekGrubu('Orta kayıt', [Secenek('Yok'), Secenek('Var', katsayi: 1.03)]),
    SecenekGrubu('Kesim programı', [
      Secenek('Yok'),
      Secenek('KNN112 düz oluk'),
      Secenek('KNN112 oval oluk'),
    ]),
    _aluMarka,
    _seri,
    _renk,
  ],
);

const _zipKumas = SecenekGrubu('Kumaş', [
  Secenek('Screen yerli'),
  Secenek('Screen ithal (İtalyan)', katsayi: 1.35),
  Secenek('Blackout yerli', katsayi: 1.15),
  Secenek('Blackout ithal (İtalyan)', katsayi: 1.5),
  Secenek('Şeffaf PVC', katsayi: 1.1),
  Secenek('Desenli / baskılı', katsayi: 1.4),
]);
const _zipMotor = SecenekGrubu('Motor markası', [
  Secenek('Standart (yerli)'),
  Secenek('Somfy', katsayi: 1.12),
  Secenek('Nice', katsayi: 1.08),
  Secenek('Becker', katsayi: 1.1),
  Secenek('Mosel', katsayi: 1.04),
]);

const zipPerde = Urun(
  id: 'zip_perde',
  ad: 'Zip perde',
  aciklama: 'Dikey zip perde · motorlu',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [
    SecenekGrubu('Yön', [Secenek('Dikey'), Secenek('Yatay (tavan)', katsayi: 1.2)]),
    _zipKumas,
    SecenekGrubu('Hareket', [Secenek('Motorlu', ekKurus: 700000), Secenek('Motorlu + kumanda', ekKurus: 900000)]),
    _zipMotor,
    _renk,
  ],
);

const tavanZip = Urun(
  id: 'tavan_zip',
  ad: 'Tavan zip',
  aciklama: 'Yatay / eğimli tavan zip sistemi',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [
    _zipKumas,
    SecenekGrubu('Hareket', [Secenek('Manuel'), Secenek('Motorlu', ekKurus: 900000), Secenek('Motorlu + sensör', ekKurus: 1400000)]),
    _zipMotor,
    _renk,
  ],
);

const sineklik = Urun(
  id: 'sineklik',
  ad: 'Sineklik',
  aciklama: 'Plise · menteşeli · sürme · stor',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [
    SecenekGrubu('Tip', [Secenek('Plise'), Secenek('Menteşeli', katsayi: 0.9), Secenek('Sürme', katsayi: 0.95), Secenek('Stor', katsayi: 0.85)]),
    _renk,
  ],
);

/// Hareketli rüzgar kırıcı: küpeşte gibi, cam paneller manuel ya da
/// motorla yükselip alçalır. Metretül bazlı.
const ruzgarKirici = Urun(
  id: 'ruzgar_kirici',
  ad: 'Rüzgar kırıcı',
  aciklama: 'Hareketli cam · manuel / motorlu · kafe önü, teras',
  olcuTipi: OlcuTipi.dogrusal,
  gruplar: [
    SecenekGrubu('Hareket', [
      Secenek('Manuel'),
      Secenek('Motorlu', katsayi: 1.2, ekKurus: 1200000),
      Secenek('Sabit', katsayi: 0.8),
    ]),
    SecenekGrubu('Model', [Secenek('Standart'), Secenek('Önü saksılıklı', katsayi: 1.3)]),
    SecenekGrubu('Cam', [Secenek('Ön sabit 10 mm + hareketli 8 mm temperli'), Secenek('Ön sabit 10 mm + hareketli 8 mm lamine', katsayi: 1.15)]),
    _renk,
  ],
);

const kupesteVeRuzgar = Urun(
  id: 'grp_kupeste',
  ad: 'Küpeşte ve rüzgar kırıcı',
  aciklama: 'Küpeşte · korkuluk · rüzgar kırıcı',
  olcuTipi: OlcuTipi.dogrusal,
  gruplar: [],
  altUrunler: [kupeste, ruzgarKirici],
);

const kepenkVeKapi = Urun(
  id: 'grp_kepenk',
  ad: 'Kepenk ve kapı sistemleri',
  aciklama: 'Kepenk · seksiyonel · otomatik geçiş',
  olcuTipi: OlcuTipi.yuzey,
  gruplar: [],
  altUrunler: [kepenk, seksiyonelKapi, otomatikGecis],
);

const projeTurleri = [
  ProjeTuru('ev', 'Ev', 'Pencere, cam balkon, küpeşte, kepenk', [pencere, camSistemleri, kupesteVeRuzgar, sineklik, zipPerde, kepenkVeKapi]),
  ProjeTuru('dukkan', 'Dükkan', 'Vitrin, kompozit cephe, kepenk', [vitrin, kompozit, kupesteVeRuzgar, zipPerde, kepenkVeKapi]),
  ProjeTuru('insaat', 'İnşaat', 'Pozlar + daire sayısı ile toplu teklif', [pencere, camSistemleri, kupesteVeRuzgar, sineklik, kepenkVeKapi]),
  ProjeTuru('kis_bahcesi', 'Kış bahçesi', 'Hazır şablonlar', [kisBahcesi, tavanZip, zipPerde, kupesteVeRuzgar, kepenkVeKapi]),
];
