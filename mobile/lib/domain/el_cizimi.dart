import 'dart:math';

/// Elle çizilen pencereyi düzgün çerçeve, kayıt ve kanada çevirir.
/// Çizimden yalnız şekil ve oran alınır; en ve boy ölçüsünü her zaman usta girer.
typedef Nokta = Point<double>;
typedef Cizgi = List<Nokta>;
typedef Cerceve = Rectangle<double>;

/// Bir yöndeki kayıtlar. Usta ölçü vermediyse çizimdeki oranlar düzeltilerek
/// kullanılır; ölçü verdiyse (sürükleme ya da yazma) mm değerleri aynen korunur.
class Eksen {
  const Eksen._(this._oranlar, this._mm);
  static const bos = Eksen._([], null);

  factory Eksen.mm(Iterable<int> mm) => Eksen._(const [], [...mm]..sort());
  factory Eksen.oran(Iterable<double> oranlar) => Eksen._([...oranlar]..sort(), null);
  factory Eksen.esit(int n) => Eksen.oran([for (var i = 1; i <= n; i++) i / (n + 1)]);

  final List<double> _oranlar;
  final List<int>? _mm;

  int get adet => _mm?.length ?? _oranlar.length;

  /// Elle çizilen kayıtlar eşit aralığa bu kadar yakınsa eşit kabul edilir.
  static const _tolerans = 0.05;

  bool get esitMi {
    if (_mm != null) return false;
    final n = _oranlar.length;
    for (var i = 0; i < n; i++) {
      if ((_oranlar[i] - (i + 1) / (n + 1)).abs() > _tolerans) return false;
    }
    return true;
  }

  /// Kayıt yerleri (mm, soldan / üstten).
  List<int> konumlar(int boyut) {
    if (_mm != null) return _mm;
    final n = _oranlar.length;
    if (esitMi) return [for (var i = 1; i <= n; i++) (boyut * i / (n + 1)).round()];
    final o = _oranlar;
    final mm = [for (final v in o) (v * boyut / 10).round() * 10];
    final simetrik = [for (var i = 0; i < n; i++) (o[i] + o[n - 1 - i] - 1).abs() <= _tolerans].every((v) => v);
    if (simetrik) {
      for (var i = 0; i < n ~/ 2; i++) {
        mm[i] = ((o[i] + 1 - o[n - 1 - i]) / 2 * boyut / 10).round() * 10;
        mm[n - 1 - i] = boyut - mm[i];
      }
      if (n.isOdd) mm[n ~/ 2] = (boyut / 2).round();
    }
    return mm;
  }

  /// Kalemde saklanan ölçüler; eşit aralıkta boştur (uygulamanın standardı).
  List<int> olculer(int boyut) => esitMi ? const [] : konumlar(boyut);

  bool gecerli(int boyut) {
    var once = 0;
    for (final v in konumlar(boyut)) {
      if (v <= once) return false;
      once = v;
    }
    return once < boyut;
  }

  /// Aynı yerin üstünden ikinci kez geçilirse yeni kayıt eklenmez.
  Eksen ekle(double oran, int boyut) {
    if (konumlar(boyut).any((v) => (v / boyut - oran).abs() < _tolerans)) return this;
    return _mm == null ? Eksen.oran([..._oranlar, oran]) : Eksen.mm([..._mm, (oran * boyut / 10).round() * 10]);
  }

  Eksen tasi(int i, int mm, int boyut) => Eksen.mm([...konumlar(boyut)]..[i] = mm);

  Eksen sil(int i) => _mm == null ? Eksen.oran([..._oranlar]..removeAt(i)) : Eksen.mm([..._mm]..removeAt(i));
}

/// Çizimin düzeltilmiş hali.
class Taslak {
  const Taslak({
    this.dikey = Eksen.bos,
    this.yatay = Eksen.bos,
    this.kirikKose = 0,
    this.kirikEnOran = 0,
    this.kirikBoyOran = 0,
    this.sagOran,
    this.kanat,
    this.kanatYerleri = const [],
  });

  final Eksen dikey, yatay;

  /// 0 yok, 1 sol üst, 2 sağ üst, 3 iki üst köşe (Kalem.kirikKose ile aynı).
  final int kirikKose;
  final double kirikEnOran, kirikBoyOran;

  /// Eğimli (trapez) ise sağ yükseklik / sol yükseklik.
  final double? sagOran;

  /// Katalogdaki kanat adı; çizilmediyse null.
  final String? kanat;

  /// Kanatların çerçeve içindeki yeri (0–1).
  final List<Nokta> kanatYerleri;

  Taslak kopya({Eksen? dikey, Eksen? yatay, String? kanat, List<Nokta>? kanatYerleri}) => Taslak(
        dikey: dikey ?? this.dikey,
        yatay: yatay ?? this.yatay,
        kirikKose: kirikKose,
        kirikEnOran: kirikEnOran,
        kirikBoyOran: kirikBoyOran,
        sagOran: sagOran,
        kanat: kanat ?? this.kanat,
        kanatYerleri: kanatYerleri ?? this.kanatYerleri,
      );

  /// Noktanın düştüğü bölme (soldan sağa, üstten alta).
  int bolmeBul(Nokta o, int en, int boy) {
    final sut = dikey.konumlar(en).where((v) => v < o.x * en).length;
    final sat = yatay.konumlar(boy).where((v) => v < o.y * boy).length;
    return sat * (dikey.adet + 1) + sut;
  }

  /// Bölmenin çerçeve içindeki sınırları (0–1).
  Cerceve bolme(int i, int en, int boy) {
    final xs = [0, ...dikey.konumlar(en), en], ys = [0, ...yatay.konumlar(boy), boy];
    final sut = i % (dikey.adet + 1), sat = i ~/ (dikey.adet + 1);
    return Rectangle.fromPoints(Point(xs[sut] / en, ys[sat] / boy), Point(xs[sut + 1] / en, ys[sat + 1] / boy));
  }

  List<int> kanatBolmeleri(int en, int boy) => {for (final y in kanatYerleri) bolmeBul(y, en, boy)}.toList()..sort();
}

class CizimYorumu {
  const CizimYorumu(this.taslak, {this.anlasildi = true, this.uyari});
  final Taslak taslak;

  /// false ise çizgi bekletilir (ör. kanat işaretinin ilk yarısı).
  final bool anlasildi;
  final String? uyari;
}

class _Parca {
  const _Parca(this.a, this.b);
  final Nokta a, b;
  double get dx => (a.x - b.x).abs();
  double get dy => (a.y - b.y).abs();
  double get boy => a.distanceTo(b);
  Nokta get orta => Point((a.x + b.x) / 2, (a.y + b.y) / 2);
  bool get yatayMi => dx > 0 && dy / dx <= _tan20;
  bool get dikeyMi => dy > 0 && dx / dy <= _tan20;
  Nokta get ust => a.y < b.y ? a : b;
  Nokta get alt => a.y < b.y ? b : a;
  Nokta get sol => a.x < b.x ? a : b;
  Nokta get sag => a.x < b.x ? b : a;
  double yAt(double x) => a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x);
}

final _tan20 = tan(20 * pi / 180);
final _tan8 = tan(8 * pi / 180);

Cerceve _sinir(Iterable<Nokta> n) {
  final xs = n.map((p) => p.x), ys = n.map((p) => p.y);
  return Rectangle.fromPoints(Point(xs.reduce(min), ys.reduce(min)), Point(xs.reduce(max), ys.reduce(max)));
}

double _kosegen(Cerceve r) => r.topLeft.distanceTo(r.bottomRight);

double _uzaklik(Nokta p, Nokta a, Nokta b) {
  final l2 = a.squaredDistanceTo(b);
  if (l2 == 0) return p.distanceTo(a);
  final t = (((p.x - a.x) * (b.x - a.x) + (p.y - a.y) * (b.y - a.y)) / l2).clamp(0.0, 1.0);
  return p.distanceTo(Point(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t));
}

/// Titrek çizgiyi köşe noktalarına indirger (Ramer–Douglas–Peucker).
Cizgi _sadelestir(Cizgi c, double tolerans) {
  if (c.length < 3) return c;
  var en = 0.0, yer = 0;
  for (var i = 1; i < c.length - 1; i++) {
    final u = _uzaklik(c[i], c.first, c.last);
    if (u > en) (en, yer) = (u, i);
  }
  if (en <= tolerans) return [c.first, c.last];
  return [..._sadelestir(c.sublist(0, yer + 1), tolerans)..removeLast(), ..._sadelestir(c.sublist(yer), tolerans)];
}

/// Çizginin düz parçaları; el titremesiyle bölünen kenarlar birleştirilir.
List<_Parca> _parcalar(Cizgi c, double tolerans) {
  final k = _sadelestir(c, tolerans);
  final p = [for (var i = 0; i + 1 < k.length; i++) _Parca(k[i], k[i + 1])];
  for (var i = 0; i + 1 < p.length;) {
    final u = p[i].b - p[i].a, v = p[i + 1].b - p[i + 1].a;
    final aci = atan2(u.x * v.y - u.y * v.x, u.x * v.x + u.y * v.y).abs();
    if (aci < 20 * pi / 180) {
      p[i] = _Parca(p[i].a, p[i + 1].b);
      p.removeAt(i + 1);
    } else {
      i++;
    }
  }
  return p;
}

/// Çizgilerden dış çerçeveyi bulur; dört kenar tamamlanmadıysa null.
/// Çerçeveyle birlikte çizilmiş kayıt ve kanat işaretleri de okunur.
(Cerceve, CizimYorumu)? cerceveBul(List<Cizgi> cizgiler, {required int en, required int boy, required List<String> kanatAdlari, bool formVar = true}) {
  final dolu = [for (final c in cizgiler) if (c.length > 1) c];
  if (dolu.isEmpty) return null;
  final s = _sinir(dolu.expand((c) => c));
  if (s.width < 60 || s.height < 60) return null;
  final parcalar = [for (final c in dolu) _parcalar(c, _kosegen(s) * 0.035)];
  final tum = parcalar.expand((p) => p).toList();

  final dikeyler = tum.where((p) => p.dikeyMi && p.dy >= s.height * 0.25).toList()..sort((a, b) => a.orta.x.compareTo(b.orta.x));
  if (dikeyler.length < 2) return null;
  final sol = dikeyler.first, sag = dikeyler.last;
  final x0 = sol.orta.x, x1 = sag.orta.x, w = x1 - x0;
  if (w < s.width * 0.6) return null;

  final altlar = tum.where((p) => p.yatayMi && p.dx >= w * 0.3).toList()..sort((a, b) => a.orta.y.compareTo(b.orta.y));
  final ustler = tum.where((p) => p.dy <= p.dx && p.dx >= w * 0.3).toList()..sort((a, b) => a.orta.y.compareTo(b.orta.y));
  if (altlar.isEmpty || ustler.isEmpty) return null;
  final alt = altlar.last, ust = ustler.first;
  final y1 = alt.orta.y, h = y1 - min(ust.a.y, ust.b.y);
  if (identical(alt, ust) || h < 40) return null;
  if ((sol.alt.y - y1).abs() > h * 0.2 || (sag.alt.y - y1).abs() > h * 0.2) return null;

  final yL = ust.yAt(x0), yR = ust.yAt(x1);
  // Üst çizgi yan kenarların tepesinden aşağıdaysa o bir yatay kayıttır, üst kenar henüz yok.
  if (yL > sol.ust.y + h * 0.2 || yR > sag.ust.y + h * 0.2) return null;

  _Parca? kesik(_Parca yan, Nokta ustUc) {
    if ((ustUc.x - yan.orta.x).abs() < w * 0.1 || yan.ust.y - ustUc.y < h * 0.1) return null;
    final pay = _kosegen(s) * 0.12;
    return tum
        .where((p) => !identical(p, yan) && !identical(p, ust))
        .where((p) => p.alt.distanceTo(yan.ust) < pay && p.ust.distanceTo(ustUc) < pay)
        .firstOrNull;
  }

  final kSol = kesik(sol, ust.sol), kSag = kesik(sag, ust.sag);
  // Yan kenar üst kenara ulaşmıyorsa ve köşe kesiği de yoksa çizim bitmemiştir.
  if (kSol == null && sol.ust.y - yL > h * 0.2 || kSag == null && sag.ust.y - yR > h * 0.2) return null;

  final kirik = (kSol == null ? 0 : 1) + (kSag == null ? 0 : 2);
  final egim = (yR - yL) - (alt.yAt(x1) - alt.yAt(x0));
  final egimli = kirik == 0 && egim.abs() > h * 0.12 && egim.abs() > w * _tan8;
  final y0 = egimli ? min(yL, yR) : ust.orta.y;
  final cerceve = Rectangle.fromPoints(Point(x0, y0), Point(x1, y1));
  final kesikler = [(kSol, sol), (kSag, sag)].where((k) => k.$1 != null).toList();
  double ort(Iterable<double> v) => v.reduce((a, b) => a + b) / v.length;

  var t = Taslak(
    kirikKose: formVar ? kirik : 0,
    kirikEnOran: kesikler.isEmpty ? 0 : (ort(kesikler.map((k) => (k.$1!.ust.x - k.$2.orta.x).abs())) / w).clamp(0, kirik == 3 ? 0.5 : 1).toDouble(),
    kirikBoyOran: kesikler.isEmpty ? 0 : (ort(kesikler.map((k) => k.$1!.alt.y - y0)) / cerceve.height).clamp(0, 1).toDouble(),
    sagOran: egimli && formVar ? (y1 - yR) / (y1 - yL) : null,
  );
  String? uyari = (kirik > 0 || egimli) && !formVar ? 'Bu üründe eğimli ya da kırık köşe yok, düz çerçeve yapıldı.' : null;

  final kenarlar = {sol, sag, alt, ust, ?kSol, ?kSag};
  final kalan = <Cizgi>[];
  for (var i = 0; i < dolu.length; i++) {
    if (!parcalar[i].any(kenarlar.contains)) {
      kalan.add(dolu[i]);
      continue;
    }
    for (final p in parcalar[i].where((p) => !kenarlar.contains(p))) {
      if (_kayitEkle(t, cerceve, p, en, boy) case final y?) {
        t = y.taslak;
        uyari ??= y.uyari;
      }
    }
  }
  // Önce kayıtlar, sonra kanatlar: kanadın bölmesi kayıtlara göre bulunur.
  final bekleyen = <Cizgi>[];
  for (final kanatMi in [false, true]) {
    for (final c in kalan) {
      final duz = _parcalar(c, _kosegen(_sinir(c)) * 0.06).every((p) => p.yatayMi || p.dikeyMi);
      if (duz == kanatMi) continue;
      final y = cizgiEkle(t, cerceve, c, en: en, boy: boy, kanatAdlari: kanatAdlari, bekleyen: bekleyen);
      t = y.taslak;
      uyari ??= y.uyari;
      if (y.anlasildi) {
        bekleyen.clear();
      } else {
        bekleyen.add(c);
      }
    }
  }
  return (cerceve, CizimYorumu(t, uyari: uyari));
}

const _kismiUyari = 'Kayıt boydan boya uzatıldı; yarım kayıt henüz desteklenmiyor.';

CizimYorumu? _kayitEkle(Taslak t, Cerceve r, _Parca p, int en, int boy) {
  if (p.dikeyMi && p.dy >= r.height * 0.3) {
    final o = (p.orta.x - r.left) / r.width;
    if (o < 0.06 || o > 0.94) return CizimYorumu(t);
    return CizimYorumu(t.kopya(dikey: t.dikey.ekle(o, en)), uyari: p.dy < r.height * 0.65 ? _kismiUyari : null);
  }
  if (p.yatayMi && p.dx >= r.width * 0.3) {
    final o = (p.orta.y - r.top) / r.height;
    if (o < 0.06 || o > 0.94) return CizimYorumu(t);
    return CizimYorumu(t.kopya(yatay: t.yatay.ekle(o, boy)), uyari: p.dx < r.width * 0.65 ? _kismiUyari : null);
  }
  return null;
}

enum _Isaret { sol, sag, vasistas }

/// Çerçeve belli olduktan sonra çizilen tek çizgiyi yorumlar:
/// kayıt, kanat açılım işareti (üçgen / ok) ya da kanat çerçevesi.
CizimYorumu cizgiEkle(Taslak t, Cerceve r, Cizgi c, {required int en, required int boy, required List<String> kanatAdlari, List<Cizgi> bekleyen = const []}) {
  if (c.length < 2) return CizimYorumu(t);
  final s = _sinir(c), uzun = _kosegen(s);
  // Ok ucu gibi çok kısa çizgiler ve kazara dokunuşlar yok sayılır.
  if (uzun < _kosegen(r) * 0.06) return CizimYorumu(t);

  Nokta oran(Nokta p) => Point(((p.x - r.left) / r.width).clamp(0.001, 0.999), ((p.y - r.top) / r.height).clamp(0.001, 0.999));
  Nokta orta(Iterable<Nokta> n) => Point(n.map((p) => p.x).reduce((a, b) => a + b) / n.length, n.map((p) => p.y).reduce((a, b) => a + b) / n.length);
  Cerceve bolme(Nokta p) {
    final b = t.bolme(t.bolmeBul(oran(p), en, boy), en, boy);
    return Rectangle(r.left + b.left * r.width, r.top + b.top * r.height, b.width * r.width, b.height * r.height);
  }

  final hepsi = _parcalar(c, max(3, uzun * 0.06));
  final toplam = hepsi.fold(0.0, (a, p) => a + p.boy);
  final parca = hepsi.where((p) => p.boy >= toplam * 0.12).toList();
  if (parca.isEmpty) return CizimYorumu(t, anlasildi: false);

  _Isaret? isaret(Nokta a, Nokta tepe, Nokta b) {
    final h = bolme(orta([a, tepe, b]));
    final dx = (a.x - b.x).abs(), dy = (a.y - b.y).abs();
    final mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2;
    if (dy >= h.height * 0.3 && dx <= dy * 0.5 && (tepe.x - mx).abs() >= h.width * 0.25 && (tepe.y - my).abs() <= dy * 0.35) {
      return tepe.x < mx ? _Isaret.sol : _Isaret.sag;
    }
    if (dx >= h.width * 0.3 && dy <= dx * 0.5 && my - tepe.y >= h.height * 0.3 && (tepe.x - mx).abs() <= dx * 0.35) return _Isaret.vasistas;
    return null;
  }

  CizimYorumu kanat(_Isaret i, Nokta yer) => _kanatEkle(t, i, oran(yer), en, boy, kanatAdlari);

  final kapali = c.first.distanceTo(c.last) < toplam * 0.15;
  if (parca.length == 2) {
    if (isaret(parca[0].a, parca[0].b, parca[1].b) case final i?) return kanat(i, orta([parca[0].a, parca[0].b, parca[1].b]));
  }
  if (parca.length == 3 && kapali) {
    final n = [for (final p in parca) p.a];
    for (var k = 0; k < 3; k++) {
      if (isaret(n[k], n[(k + 1) % 3], n[(k + 2) % 3]) case final i?) return kanat(i, orta(n));
    }
  }
  if (parca.length >= 4 && kapali && parca.every((p) => p.yatayMi || p.dikeyMi)) {
    // Bölmenin içine çizilen dikdörtgen: kanat çerçevesi. Tüm çerçevenin üstünden geçmek bir şey eklemez.
    final m = orta([s.topLeft, s.bottomRight]), h = bolme(m);
    if (s.width >= h.width * 0.55 && s.height >= h.height * 0.55 && s.width <= h.width * 1.15 && s.height <= h.height * 1.15) {
      return CizimYorumu(_yerEkle(t, oran(m), en, boy));
    }
    if (s.width >= r.width * 0.85 && s.height >= r.height * 0.85) return CizimYorumu(t);
  }

  final ana = parca.reduce((a, b) => a.boy >= b.boy ? a : b);
  if (ana.yatayMi && (parca.length == 1 || ana.boy >= toplam * 0.5)) {
    final h = bolme(ana.orta);
    if (ana.dx >= h.width * 0.2 && ana.sol.x > h.left + h.width * 0.1 && ana.sag.x < h.right - h.width * 0.1) {
      return _tipEkle(t, _ad(kanatAdlari, 'Sürme'), oran(ana.orta), en, boy);
    }
  }

  if (parca.length == 1 && ana.dx > ana.dy * _tan8 && ana.dy > ana.dx * _tan8) {
    // Kanat üçgeni iki ayrı çizgiyle çizildiyse diğer yarısıyla birleştir.
    for (final d in bekleyen) {
      final q = _Parca(d.first, d.last);
      for (final (u, v) in [(ana.a, ana.b), (ana.b, ana.a)]) {
        for (final (x, y) in [(q.a, q.b), (q.b, q.a)]) {
          if (u.distanceTo(x) > min(ana.boy, q.boy) * 0.25) continue;
          final tepe = orta([u, x]);
          if (isaret(v, tepe, y) case final i?) return kanat(i, orta([v, tepe, y]));
        }
      }
    }
    if (!ana.yatayMi && !ana.dikeyMi) return CizimYorumu(t, anlasildi: false);
  }

  CizimYorumu? sonuc;
  for (final p in parca) {
    if (_kayitEkle(sonuc?.taslak ?? t, r, p, en, boy) case final y?) sonuc = CizimYorumu(y.taslak, uyari: sonuc?.uyari ?? y.uyari);
  }
  return sonuc ?? CizimYorumu(t, anlasildi: false);
}

String? _ad(List<String> adlar, String bas, [String icinde = '']) => adlar.where((a) => a.startsWith(bas) && a.contains(icinde)).firstOrNull;

Taslak _yerEkle(Taslak t, Nokta yer, int en, int boy) {
  final i = t.bolmeBul(yer, en, boy);
  if (t.kanatBolmeleri(en, boy).contains(i)) return t;
  final b = t.bolme(i, en, boy);
  return t.kopya(kanatYerleri: [...t.kanatYerleri, Point(b.left + b.width / 2, b.top + b.height / 2)]);
}

CizimYorumu _kanatEkle(Taslak t, _Isaret i, Nokta yer, int en, int boy, List<String> adlar) {
  final ayniBolme = t.kanatBolmeleri(en, boy).contains(t.bolmeBul(yer, en, boy));
  final once = t.kanat ?? '';
  final yan = switch (i) { _Isaret.sol => 'sol', _Isaret.sag => 'sağ', _Isaret.vasistas => once.contains('sağ') ? 'sağ' : 'sol' };
  // Aynı bölmede hem yan açılım hem vasistas: çift açılım.
  final cift = ayniBolme && (i == _Isaret.vasistas ? once.startsWith('Açılır') : once.startsWith('Vasistas'));
  final ad = (cift ? _ad(adlar, 'Çift', yan) : null) ?? (i == _Isaret.vasistas ? _ad(adlar, 'Vasistas') : _ad(adlar, 'Açılır', yan));
  return _tipEkle(t, ad, yer, en, boy);
}

CizimYorumu _tipEkle(Taslak t, String? ad, Nokta yer, int en, int boy) {
  if (ad == null) return CizimYorumu(t, uyari: 'Bu kanat tipi seçili üründe yok.');
  final i = t.bolmeBul(yer, en, boy);
  final baska = t.kanat != null && t.kanat != ad && t.kanatBolmeleri(en, boy).any((b) => b != i);
  return CizimYorumu(
    _yerEkle(t, yer, en, boy).kopya(kanat: ad),
    uyari: baska ? 'Bir pozda tek kanat tipi olur; hepsi "$ad" yapıldı.' : null,
  );
}
