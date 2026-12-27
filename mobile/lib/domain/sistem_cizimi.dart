part of 'el_cizimi.dart';

/// Pencere dışındaki sistemlerde elle çizimin türü.
enum SistemCizimi {
  /// Cam balkon: üstten plan (düz / L / U).
  plan,

  /// Küpeşte, rüzgar kırıcı: tek hat (düz / merdiven).
  hat,

  /// Karşıdan görünüş: dikdörtgen ve içindeki işaretler.
  cephe,
}

SistemCizimi sistemCizimi(String urunId) => switch (urunId) {
      'cam_balkon' || 'surme_balkon' || 'giyotin' => SistemCizimi.plan,
      'kupeste' || 'ruzgar_kirici' => SistemCizimi.hat,
      _ => SistemCizimi.cephe,
    };

/// Çizimle değişen seçenek grubu.
String? cizimGrubu(String urunId) => switch (urunId) {
      'cam_balkon' || 'surme_balkon' || 'giyotin' => 'Tasarım',
      'kupeste' => 'Kullanım',
      'sineklik' => 'Tip',
      'kepenk' => 'Kutu',
      'seksiyonel' => 'Yaya kapısı',
      'kompozit' => 'Tabela yeri',
      'kis_bahcesi' => 'Kapı yeri',
      _ => null,
    };

/// Camların cephelere dağılımı: cephe enine göre, her cephede en az bir cam.
List<int> camDagit(int cam, List<int> cepheler) {
  final top = max(1, cepheler.fold<int>(0, (a, b) => a + b));
  final sonuc = <int>[];
  var kalan = cam;
  for (var i = 0; i < cepheler.length; i++) {
    final n = i == cepheler.length - 1 ? kalan : (cam * cepheler[i] / top).round().clamp(1, max(1, kalan - (cepheler.length - 1 - i))).toInt();
    sonuc.add(n);
    kalan -= n;
  }
  return sonuc;
}

double _boyu(Cizgi c) => [for (var i = 0; i + 1 < c.length; i++) c[i].distanceTo(c[i + 1])].fold(0, (a, b) => a + b);

/// Köşe noktaları; köşedeki küçük kıvrımlar atılır.
Cizgi _koseler(Cizgi c) {
  final p = _parcalar(c, max(4, _kosegen(_sinir(c)) * 0.07));
  final top = p.fold(0.0, (a, e) => a + e.boy);
  final uzun = p.where((e) => e.boy >= top * 0.1).toList();
  return uzun.isEmpty ? const [] : [uzun.first.a, for (var i = 0; i + 1 < uzun.length; i++) Point((uzun[i].b.x + uzun[i + 1].a.x) / 2, (uzun[i].b.y + uzun[i + 1].a.y) / 2), uzun.last.b];
}

/// Balkon planı: 2–4 köşe noktası (1–3 cephe). Cepheler soldan sayılır.
/// Çizgi [once] planının ucuna değiyorsa ona yeni cephe olarak eklenir.
Cizgi? planOku(Cizgi c, [Cizgi? once]) {
  if (c.length < 2) return null;
  var k = _koseler(c);
  if (k.length < 2 || _boyu(k) < 60) return null;
  if (once != null) {
    final pay = max(24, _kosegen(_sinir(once)) * 0.12);
    if (_boyu(k) < _kosegen(_sinir(once)) * 0.25) return null;
    if (k.last.distanceTo(once.last) < pay || k.last.distanceTo(once.first) < pay) k = k.reversed.toList();
    if (k.first.distanceTo(once.last) < pay) {
      k = [...once, ...k.skip(1)];
    } else if (k.first.distanceTo(once.first) < pay) {
      k = [...once.reversed, ...k.skip(1)];
    } else {
      return null;
    }
    k = _koseler(k);
  }
  if (k.length < 2 || k.length > 4) return null;
  // Yataya / dikeye yakın cepheler tam yatay / dikey olur.
  for (var i = 0; i + 1 < k.length; i++) {
    final p = _Parca(k[i], k[i + 1]);
    if (p.yatayMi) k[i + 1] = Point(k[i + 1].x, k[i].y);
    if (p.dikeyMi) k[i + 1] = Point(k[i].x, k[i + 1].y);
  }
  return k.last.x < k.first.x ? k.reversed.toList() : k;
}

/// Plandaki bir cepheyi kesen kısa çizgi: cam ayrımı.
bool camAyrimiMi(Cizgi c, Cizgi plan) {
  if (c.length < 2) return false;
  final p = _Parca(c.first, c.last);
  for (var i = 0; i + 1 < plan.length; i++) {
    final f = _Parca(plan[i], plan[i + 1]);
    if (p.boy > f.boy * 0.5 || p.boy < 8) continue;
    final u = f.b - f.a, v = p.b - p.a;
    final dik = (u.x * v.y - u.y * v.x).abs() / (f.boy * p.boy);
    if (dik > 0.7 && _uzaklik(p.orta, f.a, f.b) < max(12, p.boy * 0.6)) return true;
  }
  return false;
}

/// Küpeşte hattı: iki uç. 12 dereceden dikse merdiven sayılır. Basamaklı
/// çizim ve dikdörtgen de olur.
({Nokta a, Nokta b, bool egimli})? hatOku(Cizgi c) {
  if (c.length < 2) return null;
  final s = _sinir(c);
  if (s.width < 60) return null;
  var p = _Parca(c.first, c.last);
  if (p.boy < _kosegen(s) * 0.5) {
    final uzun = _parcalar(c, _kosegen(s) * 0.05).where((e) => e.dx > e.dy).toList();
    if (uzun.isEmpty) return null;
    p = uzun.reduce((a, b) => a.boy >= b.boy ? a : b);
  }
  if (p.dx < 60 || p.dy > p.dx * 1.75) return null;
  if (p.dy >= p.dx * tan(12 * pi / 180)) return (a: p.sol, b: p.sag, egimli: true);
  return (a: Point(p.sol.x, p.orta.y), b: Point(p.sag.x, p.orta.y), egimli: false);
}

/// Karşıdan görünüşte dış çerçeve; içindeki çizgiler ayrıca [cepheEkle]ye verilir.
(Cerceve, List<Cizgi>)? cepheBul(List<Cizgi> cizgiler) {
  final b = cerceveBul(cizgiler, en: 1000, boy: 1000, kanatAdlari: const [], formVar: false);
  if (b == null) return null;
  final r = b.$1;
  return (
    r,
    [
      for (final c in cizgiler)
        if (c.length > 1)
          if (_sinir(c) case final s when s.width < r.width * 0.85 || s.height < r.height * 0.85) c,
    ],
  );
}

class CepheYorumu {
  const CepheYorumu({this.dikey, this.secim, this.uyari, this.anlasildi = true});

  /// Yeni kutu profil yerleri (yalnız kış bahçesi).
  final Eksen? dikey;

  /// [cizimGrubu] içinden seçilen seçeneğin adının başı.
  final String? secim;
  final String? uyari;
  final bool anlasildi;
}

/// Cephenin içine çizilen işaret: kapı, kutu, tabela, sineklik açılımı, kutu profil.
CepheYorumu cepheEkle(String urunId, Cerceve r, Eksen dikey, Cizgi c, int en) {
  if (c.length < 2) return const CepheYorumu();
  final s = _sinir(c);
  if (_kosegen(s) < _kosegen(r) * 0.06) return const CepheYorumu();
  final gx = s.width / r.width, gy = s.height / r.height;
  final p = _parcalar(c, max(3, _kosegen(s) * 0.06));
  final toplam = p.fold(0.0, (a, e) => a + e.boy);
  final buyuk = p.where((e) => e.boy >= toplam * 0.1).toList();
  if (buyuk.isEmpty) return const CepheYorumu(anlasildi: false);
  final ana = buyuk.reduce((a, b) => a.boy >= b.boy ? a : b);
  // Üç ya da dört kenarı çizilmiş kutu: çizgi, köşegeninden belirgin uzundur.
  final kutuMu = toplam >= _kosegen(s) * 1.5 && gx >= 0.08 && gy >= 0.06;
  final yatay = ana.yatayMi && gy < 0.12, dik = ana.dikeyMi && gx < 0.12;
  final yer = ((s.left + s.width / 2 - r.left) / r.width, (s.top + s.height / 2 - r.top) / r.height);
  // Dış çerçevenin üstünden geçen çizgi bir şey eklemez.
  if (dik && (yer.$1 < 0.05 || yer.$1 > 0.95) || yatay && (yer.$2 < 0.05 || yer.$2 > 0.95)) return const CepheYorumu();
  const yok = CepheYorumu(anlasildi: false);

  switch (urunId) {
    case 'seksiyonel':
      return kutuMu && gx < 0.7 ? const CepheYorumu(secim: 'Var') : yok;
    case 'kis_bahcesi':
      if (kutuMu && gx < 0.7) return const CepheYorumu(secim: 'Ön');
      if (dik && gy >= 0.4) return CepheYorumu(dikey: dikey.bul(yer.$1, en) < 0 ? dikey.ekle(yer.$1, en) : dikey);
      return yok;
    case 'kepenk':
      return gx >= 0.5 && yer.$2 < 0.35 && (yatay || kutuMu) ? const CepheYorumu(secim: 'Ön ve arka kutu') : yok;
    case 'kompozit':
      if (yer.$2 > 0.6 || !(yatay || kutuMu)) return yok;
      return CepheYorumu(secim: gx >= 0.7 ? 'Tüm cephe' : 'Kapı üstü');
    case 'sineklik':
      final kapali = c.first.distanceTo(c.last) < toplam * 0.15;
      if (buyuk.length >= 4 && !kapali) return const CepheYorumu(secim: 'Plise');
      // Üçgenin iki kolu birbirine yakın boydadır; okun ucu ise kısadır.
      if (buyuk.length == 2 && ana.boy <= toplam * 0.65) return const CepheYorumu(secim: 'Menteşeli');
      if (ana.yatayMi && ana.boy >= toplam * 0.5) return const CepheYorumu(secim: 'Sürme');
      if (ana.dikeyMi && ana.boy >= toplam * 0.55) return const CepheYorumu(secim: 'Stor');
      if (buyuk.length == 3 && kapali) return const CepheYorumu(secim: 'Menteşeli');
      return yok;
    default:
      return const CepheYorumu(uyari: 'Bu sistemde yalnız dış çerçeve çizilir, gerisi seçeneklerden gelir.');
  }
}
