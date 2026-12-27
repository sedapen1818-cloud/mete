import 'dart:math';

import 'package:flutter/material.dart';

import '../domain/el_cizimi.dart';
import '../domain/hesap.dart';
import 'cizim_ortak.dart';
import 'tema.dart';

/// Pencere dışındaki sistemlerin elle çiziminden kalem ekranına dönen sonuç.
class SistemCizimSonucu {
  const SistemCizimSonucu({required this.enler, this.boyMm, this.onYukMm, this.camAdedi, this.secim, this.kutuYerleri});

  /// Cephe enleri; plan dışında tek değer.
  final List<int> enler;
  final int? boyMm, onYukMm, camAdedi;

  /// Çizim grubunda seçilen seçeneğin sırası.
  final int? secim;
  final List<int>? kutuYerleri;
}

/// Cam balkon planı, küpeşte hattı ve diğer sistemlerin karşıdan görünüşü.
class SistemCizimEkrani extends StatefulWidget {
  const SistemCizimEkrani({super.key, required this.kalem});
  final Kalem kalem;

  @override
  State<SistemCizimEkrani> createState() => _SistemCizimEkraniState();
}

typedef _Durum = ({Cizgi? hat, Rect? cerceve, Eksen dikey, int secim, List<Cizgi> bekleyen, List<String> yazilar});

class _SistemCizimEkraniState extends State<SistemCizimEkrani> {
  Kalem get k => widget.kalem;
  late final SistemCizimi _tur = sistemCizimi(k.urun.id);
  late final bool _kis = k.urun.id == 'kis_bahcesi';
  late final bool _camliPlan = _tur == SistemCizimi.plan && k.urun.id != 'giyotin';
  late final _grup = k.urun.gruplar.where((g) => g.ad == cizimGrubu(k.urun.id)).firstOrNull;

  late final _en = TextEditingController(text: '${k.enMm}');
  late final _en2 = TextEditingController(text: '${k.en2Mm ?? 1000}');
  late final _en3 = TextEditingController(text: '${k.en3Mm ?? 1000}');
  late final _boy = TextEditingController(text: '${k.boyMm}');
  late final _onYuk = TextEditingController(text: '${k.onYuk}');
  late final _cam = TextEditingController(text: k.camAdedi?.toString() ?? '');
  List<TextEditingController> get _alanlar => [_en, _en2, _en3, _boy, _onYuk, _cam];

  /// Plan ya da küpeşte hattının köşeleri.
  Cizgi? _hat;

  /// Karşıdan görünüşte dış çerçeve.
  Rect? _cerceve;
  Eksen _dikey = Eksen.bos;
  late int _secim = _grup == null ? 0 : (k.secimler[_grup.ad] ?? 0).clamp(0, _grup.secenekler.length - 1);

  List<Cizgi> _bekleyen = [];
  Cizgi? _aktif;
  int? _parmak;
  int? _tutulan;
  final List<_Durum> _gecmis = [];
  Size _alan = Size.zero;
  late bool _hazirCiz = _secim > 0 || _kis && k.dikeyOlculer.isNotEmpty || _camliPlan && k.camAdedi != null;
  String? _uyari;

  int _mm(TextEditingController c) => int.tryParse(c.text) ?? 0;
  bool get _cizildi => _hat != null || _cerceve != null;
  int get _cepheSayisi => _tur == SistemCizimi.plan ? _secim + 1 : 1;
  List<int> get _enler => [_mm(_en), if (_cepheSayisi > 1) _mm(_en2), if (_cepheSayisi > 2) _mm(_en3)];

  /// Görünen yükseklik: kış bahçesinde ön yükseklik, diğerlerinde boy.
  int get _yukseklik => _mm(_kis ? _onYuk : _boy);

  String? get _hata {
    for (final e in _enler) {
      if (olcuHatasi(k.urun.olcuTipi, e, _tur == SistemCizimi.hat ? 1000 : _mm(_boy), 1) case final h?) return h;
    }
    if (_kis && (_mm(_onYuk) < 200 || _mm(_onYuk) > 8000)) return 'Ön yükseklik 200–8000 mm olmalı';
    if (_camliPlan && _cam.text.trim().isNotEmpty && (_mm(_cam) < _cepheSayisi || _mm(_cam) > 40)) return 'Cam adedi $_cepheSayisi–40 olmalı';
    if (!_dikey.gecerli(_mm(_en))) return 'Kutu profil çerçevenin dışında kalıyor, üstüne dokunup düzelt.';
    return null;
  }

  @override
  void initState() {
    super.initState();
    if (_kis && k.dikeyOlculer.isNotEmpty) _dikey = Eksen.mm(k.dikeyOlculer.where((v) => v > 0 && v < k.enMm));
  }

  @override
  void dispose() {
    for (final c in _alanlar) {
      c.dispose();
    }
    super.dispose();
  }

  void _sakla() => _gecmis.add((hat: _hat, cerceve: _cerceve, dikey: _dikey, secim: _secim, bekleyen: [..._bekleyen], yazilar: [for (final c in _alanlar) c.text]));

  void _geriAl() => setState(() {
        final d = _gecmis.removeLast();
        _hat = d.hat;
        _cerceve = d.cerceve;
        _dikey = d.dikey;
        _secim = d.secim;
        _bekleyen = d.bekleyen;
        for (final (i, c) in _alanlar.indexed) {
          c.text = d.yazilar[i];
        }
        _uyari = null;
      });

  void _temizle() => setState(() {
        _sakla();
        _hat = null;
        _cerceve = null;
        _dikey = Eksen.bos;
        _secim = 0;
        _cam.text = '';
        _bekleyen = [];
        _uyari = null;
      });

  /// Seçeneğe uyan düzgün şekil; seçenek elle değişince ya da kayıtlı poz açılınca çizilir.
  void _hazirSekil() {
    final s = _alan;
    Nokta n(double x, double y) => Point(s.width * x, s.height * y);
    switch (_tur) {
      case SistemCizimi.plan:
        _hat = [if (_secim > 0) n(0.2, 0.75), n(_secim > 0 ? 0.2 : 0.12, _secim > 0 ? 0.3 : 0.5), n(_secim > 1 ? 0.8 : 0.88, _secim > 0 ? 0.3 : 0.5), if (_secim > 1) n(0.8, 0.75)];
      case SistemCizimi.hat:
        _hat = _merdiven ? [n(0.15, 0.65), n(0.85, 0.35)] : [n(0.12, 0.5), n(0.88, 0.5)];
      case SistemCizimi.cephe:
        final en = max(1, _mm(_en)), boy = max(1, _yukseklik);
        final o = min((s.width - 80) / en, (s.height - 80) / boy);
        _cerceve ??= Rect.fromCenter(center: s.center(Offset.zero), width: en * o, height: boy * o);
    }
  }

  bool get _merdiven => _grup != null && _tur == SistemCizimi.hat && _grup.secenekler[_secim].ad.startsWith('Merdiven');

  void _alanDegisti(Size yeni) {
    final eski = _alan;
    _alan = yeni;
    if (_hazirCiz) {
      _hazirCiz = false;
      _hazirSekil();
    } else if (!eski.isEmpty && eski != yeni) {
      final fx = yeni.width / eski.width, fy = yeni.height / eski.height;
      Cizgi olcekle(Cizgi z) => [for (final p in z) Point(p.x * fx, p.y * fy)];
      _hat = _hat == null ? null : olcekle(_hat!);
      _bekleyen = [for (final z in _bekleyen) olcekle(z)];
      if (_cerceve case final c?) _cerceve = Rect.fromLTRB(c.left * fx, c.top * fy, c.right * fx, c.bottom * fy);
    }
  }

  void _basla(PointerDownEvent e) {
    if (_parmak != null) return;
    FocusScope.of(context).unfocus();
    _parmak = e.pointer;
    setState(() => _aktif = [Point(e.localPosition.dx, e.localPosition.dy)]);
  }

  void _surukle(PointerMoveEvent e) {
    if (e.pointer == _parmak) setState(() => _aktif!.add(Point(e.localPosition.dx, e.localPosition.dy)));
  }

  void _birak() {
    _aktif = null;
    _parmak = null;
  }

  void _bitir(PointerUpEvent e) {
    if (e.pointer != _parmak) return;
    final c = _aktif!;
    setState(_birak);
    if (c.every((p) => p.distanceTo(c.first) <= 8)) {
      _dokun(e.localPosition);
    } else if (_hata == null) {
      setState(() {
        _sakla();
        _uyari = null;
        switch (_tur) {
          case SistemCizimi.plan:
            _planCiz(c);
          case SistemCizimi.hat:
            _hatCiz(c);
          case SistemCizimi.cephe:
            _cepheCiz(c);
        }
      });
    }
  }

  void _planCiz(Cizgi c) {
    final once = _hat;
    if (once != null && camAyrimiMi(c, once)) {
      if (_camliPlan) {
        _cam.text = '${max(_mm(_cam), _cepheSayisi) + 1}';
        _uyari = _cepheSayisi > 1 ? 'Camlar cephelere enlerine göre dağıtıldı.' : null;
      } else {
        _uyari = 'Giyotinde cam adedi kesim programından gelir.';
      }
      return;
    }
    final yeni = planOku(c, once);
    if (yeni == null) {
      _uyari = 'Bu çizgi anlaşılmadı. Balkonu üstten, en fazla 3 cephe olarak çiz.';
      return;
    }
    _hat = yeni;
    _secim = yeni.length - 2;
    if (_cepheSayisi < 2) return;
    // Diğer cephelerin eni çizimdeki orandan gelir; usta ölçüyle düzeltir.
    final boylar = [for (var i = 0; i + 1 < yeni.length; i++) yeni[i].distanceTo(yeni[i + 1])];
    for (final (i, alan) in [_en2, _en3].take(boylar.length - 1).indexed) {
      alan.text = '${((_mm(_en) * boylar[i + 1] / boylar[0] / 10).round() * 10).clamp(200, 20000)}';
    }
    _uyari = 'Diğer cephe enleri çizimdeki orandan yazıldı, ölçüp düzelt.';
  }

  void _hatCiz(Cizgi c) {
    final h = hatOku(c);
    if (h == null || _hat != null && h.a.distanceTo(h.b) < _hat!.first.distanceTo(_hat!.last) * 0.5) {
      _uyari = _hat == null ? 'Bu çizgi anlaşılmadı. Küpeştenin boyunu soldan sağa çiz.' : 'Dikme ve cam yerleri uzunluktan hesaplanır, çizmek gerekmez.';
      return;
    }
    final grup = _grup;
    if (grup == null) {
      final y = (h.a.y + h.b.y) / 2;
      _hat = [Point(h.a.x, y), Point(h.b.x, y)];
      if (h.egimli) _uyari = 'Bu sistemde eğim yok, düz yapıldı.';
      return;
    }
    _hat = [h.a, h.b];
    if (h.egimli) {
      _secim = max(0, grup.secenekler.indexWhere((s) => s.ad.startsWith('Merdiven')));
    } else if (_merdiven) {
      _secim = 0;
    }
  }

  void _cepheCiz(Cizgi c) {
    var isaretler = [c];
    if (_cerceve == null) {
      _bekleyen = [..._bekleyen, c];
      final b = cepheBul(_bekleyen);
      if (b == null) return;
      final (r, ic) = b;
      _cerceve = Rect.fromLTRB(r.left, r.top, r.right, r.bottom);
      _bekleyen = [];
      isaretler = ic;
    }
    final r = _cerceve!;
    for (final z in isaretler) {
      final y = cepheEkle(k.urun.id, Rectangle(r.left, r.top, r.width, r.height), _dikey, z, _mm(_en));
      _dikey = y.dikey ?? _dikey;
      if (y.secim case final ad?) {
        if (_kis && !k.kisAcikCepheler.contains('Ön cephe')) {
          _uyari = 'Bu şablonda ön cephe açık değil, kapı konmadı.';
        } else {
          _secim = max(0, _grup!.secenekler.indexWhere((s) => s.ad.startsWith(ad)));
        }
      }
      _uyari ??= y.anlasildi ? y.uyari : 'Bu çizgi anlaşılmadı. $_isaretler';
    }
  }

  void _dokun(Offset p) {
    final c = _cerceve;
    if (!_kis || c == null || _hata != null || !c.inflate(12).contains(p)) return;
    final en = _mm(_en), yerler = _dikey.konumlar(en);
    for (final (i, v) in yerler.indexed) {
      if ((c.left + c.width * v / en - p.dx).abs() < 18) {
        _kutuDuzenle(i, [0, ...yerler, en]);
        return;
      }
    }
  }

  Future<void> _kutuDuzenle(int i, List<int> s) async {
    setState(() => _tutulan = i);
    final mm = await showDialog<int>(context: context, builder: (_) => KayitPenceresi(baslik: 'Kutu profil', dikey: true, mm: s[i + 1], alt: s[i] + 1, ust: s[i + 2] - 1));
    if (!mounted) return;
    setState(() {
      _tutulan = null;
      if (mm == null) return;
      _sakla();
      _dikey = mm == KayitPenceresi.sil ? _dikey.sil(i) : _dikey.tasi(i, mm, _mm(_en));
    });
  }

  void _kullan() => Navigator.pop(
        context,
        SistemCizimSonucu(
          enler: _enler,
          boyMm: _tur == SistemCizimi.hat ? null : _mm(_boy),
          onYukMm: _kis ? _mm(_onYuk) : null,
          camAdedi: _camliPlan ? int.tryParse(_cam.text) : null,
          secim: _grup == null ? null : _secim,
          kutuYerleri: _kis ? _dikey.konumlar(_mm(_en)) : null,
        ),
      );

  String get _isaretler => switch (k.urun.id) {
        'kis_bahcesi' => 'Kutu profil için dik çizgi, ön kapı için dikdörtgen çiz.',
        'seksiyonel' => 'Yaya kapısı için içine dikdörtgen çiz.',
        'kepenk' => 'Kepenk kutusu için üste yatay çizgi çiz.',
        'kompozit' => 'Tabela için dikdörtgen, cephe bandı için boydan yatay çizgi çiz.',
        'sineklik' => 'Menteşeli için üçgen, sürme için yatay ok, stor için dik ok, plise için zikzak çiz.',
        _ => 'En ve boyu yaz, sonra Kullan.',
      };

  String get _ipucu => switch (_tur) {
        SistemCizimi.plan when _hat == null => 'Balkonu üstten bakar gibi çiz: düz, L ya da U.',
        SistemCizimi.plan => _camliPlan ? 'Köşeden devam ederek cephe ekle. Cam ayrımı için cepheyi kısa çizgiyle kes.' : 'Köşeden devam ederek cephe ekle.',
        SistemCizimi.hat when _grup == null => 'Rüzgar kırıcının boyunu soldan sağa çiz.',
        SistemCizimi.hat => 'Küpeştenin boyunu çiz. Eğik çizersen merdiven korkuluğu olur.',
        SistemCizimi.cephe when _cerceve == null => _bekleyen.isEmpty ? '${_kis ? 'Ön cephenin' : 'Sistemin'} dış çerçevesini çiz.' : 'Çerçeveyi tamamla: dört kenar da kapanınca kendiliğinden düzelir.',
        SistemCizimi.cephe => _isaretler,
      };

  @override
  Widget build(BuildContext context) {
    final hata = _hata, grup = _grup;
    Widget sayi(String ad, TextEditingController c, String key) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: TextField(key: Key(key), controller: c, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: ad, isDense: true), onChanged: (_) => setState(() {})),
          ),
        );
    Widget satir(List<Widget> c) => Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: Row(children: c));
    final boyAlani = sayi(_kis ? 'Derinlik (mm)' : 'Boy (mm)', _boy, 'ciz_boy');
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text('Elle çiz: ${k.urun.ad}', style: const TextStyle(fontSize: 18)), actions: [
        IconButton(key: const Key('ciz_geri'), tooltip: 'Geri al', onPressed: _gecmis.isEmpty ? null : _geriAl, icon: const Icon(Icons.undo)),
        IconButton(key: const Key('ciz_temizle'), tooltip: 'Temizle', onPressed: !_cizildi && _bekleyen.isEmpty ? null : _temizle, icon: const Icon(Icons.delete_outline)),
      ]),
      body: SafeArea(
        child: Column(children: [
          satir([
            sayi(_cepheSayisi > 1 ? '1. cephe' : _tur == SistemCizimi.hat ? 'Uzunluk (mm)' : 'En (mm)', _en, 'ciz_en'),
            if (_cepheSayisi > 1) sayi('2. cephe', _en2, 'ciz_en2'),
            if (_cepheSayisi > 2) sayi('3. cephe', _en3, 'ciz_en3'),
            if (_kis) sayi('Ön yük. (mm)', _onYuk, 'ciz_on_yuk'),
            if (_tur == SistemCizimi.cephe) boyAlani,
          ]),
          if (_tur == SistemCizimi.plan) satir([boyAlani, if (_camliPlan) sayi('Cam adedi (boş: otomatik)', _cam, 'ciz_cam')]),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SizedBox(
              height: 34,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  hata ?? _uyari ?? _ipucu,
                  key: const Key('ciz_ipucu'),
                  maxLines: 2,
                  style: TextStyle(fontSize: 12, color: hata != null ? Theme.of(context).colorScheme.error : _uyari != null ? const Color(0xFFB45309) : soluk),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: LayoutBuilder(builder: (_, b) {
                _alanDegisti(b.biggest);
                return Listener(
                  key: const Key('ciz_alan'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _basla,
                  onPointerMove: _surukle,
                  onPointerUp: _bitir,
                  onPointerCancel: (e) {
                    if (e.pointer == _parmak) setState(_birak);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _SistemCizici(
                        urunId: k.urun.id,
                        tur: _tur,
                        hat: _hat,
                        cerceve: _cerceve,
                        enler: _enler,
                        boy: _yukseklik,
                        cam: _camliPlan ? _mm(_cam) : 0,
                        dikey: hata == null ? _dikey.konumlar(_mm(_en)) : const [],
                        tutulan: _tutulan,
                        secim: grup?.secenekler[_secim].ad ?? '',
                        cizgiler: [..._bekleyen, ?_aktif],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          if (grup != null)
            SizedBox(
              height: 52,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                Center(child: Text('${grup.ad}: ', style: const TextStyle(fontSize: 12, color: soluk))),
                for (final (i, s) in grup.secenekler.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: Key('ciz_secim_$i'),
                      label: Text(s.ad, style: const TextStyle(fontSize: 12)),
                      selected: _secim == i,
                      onSelected: (_) => setState(() {
                        _sakla();
                        _secim = i;
                        _uyari = null;
                        // Küpeştede eğim değişmiyorsa ustanın çizdiği hat kalır.
                        final egimli = _hat != null && _hat!.first.y != _hat!.last.y;
                        if (_tur != SistemCizimi.hat || _hat == null || egimli != _merdiven) _hazirSekil();
                      }),
                    ),
                  ),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(width: double.infinity, child: FilledButton(key: const Key('ciz_kullan'), onPressed: !_cizildi || hata != null ? null : _kullan, child: const Text('Kullan'))),
          ),
        ]),
      ),
    );
  }
}

class _SistemCizici extends CustomPainter {
  _SistemCizici({required this.urunId, required this.tur, required this.hat, required this.cerceve, required this.enler, required this.boy, required this.cam, required this.dikey, required this.tutulan, required this.secim, required this.cizgiler});
  final String urunId, secim;
  final SistemCizimi tur;
  final Cizgi? hat;
  final Rect? cerceve;
  final List<int> enler, dikey;
  final int boy, cam;
  final int? tutulan;
  final List<Cizgi> cizgiler;

  static final _profil = Paint()..color = cizimKoyu..style = PaintingStyle.stroke..strokeWidth = 8..strokeJoin = StrokeJoin.miter;
  static final _ince = Paint()..color = mavi..style = PaintingStyle.stroke..strokeWidth = 2;

  @override
  void paint(Canvas c, Size s) {
    kagitCiz(c, s);
    final h = hat;
    if (h != null) tur == SistemCizimi.plan ? _plan(c, h) : _kupeste(c, h);
    if (cerceve != null) _cephe(c, cerceve!);
    kalemCiz(c, cizgiler);
  }

  void _plan(Canvas c, Cizgi h) {
    final n = [for (final p in h) Offset(p.x, p.y)];
    c.drawPath(Path()..addPolygon(n, false), _profil);
    c.drawPath(Path()..addPolygon(n, false), Paint()..color = cizimCam..style = PaintingStyle.stroke..strokeWidth = 3);
    final orta = n.reduce((a, b) => a + b) / n.length.toDouble();
    final camlar = cam >= enler.length ? camDagit(cam, enler) : List.filled(enler.length, 1);
    for (var i = 0; i + 1 < n.length && i < enler.length; i++) {
      final a = n[i], b = n[i + 1], yon = (b - a) / (b - a).distance, dik = Offset(-yon.dy, yon.dx);
      for (var j = 1; j < camlar[i]; j++) {
        final p = Offset.lerp(a, b, j / camlar[i])!;
        c.drawLine(p - dik * 9, p + dik * 9, _ince);
      }
      // Yazı planın dış tarafında durur.
      final m = Offset.lerp(a, b, 0.5)!, d = m - orta;
      final dis = d.dx * dik.dx + d.dy * dik.dy >= 0 ? dik : -dik;
      olcuYaz(c, enler.length > 1 ? '${i + 1}. cephe ${enler[i]}' : '${enler[i]}', m + dis * 24, aci: yon.dx.abs() < 0.5 ? dikYazi : 0);
    }
  }

  void _kupeste(Canvas c, Cizgi h) {
    final a = Offset(h.first.x, h.first.y), b = Offset(h.last.x, h.last.y);
    const yuk = Offset(0, 70);
    c.drawPath(Path()..addPolygon([a, b, b + yuk, a + yuk], true), Paint()..color = cizimCam);
    final n = max(1, (enler.first / 1000).round());
    for (var i = 0; i <= n; i++) {
      final p = Offset.lerp(a, b, i / n)!;
      c.drawLine(p, p + yuk, Paint()..color = cizimKoyu..strokeWidth = 4);
    }
    c.drawLine(a, b, _profil);
    c.drawLine(a + yuk, b + yuk, Paint()..color = cizimKoyu..strokeWidth = 2);
    olcuYaz(c, '${enler.first}', Offset.lerp(a, b, 0.5)! + yuk + const Offset(0, 18), aci: (b - a).direction);
  }

  void _cephe(Canvas c, Rect r) {
    final kalin = Paint()..color = cizimKoyu..strokeWidth = 5;
    c.drawRect(r, Paint()..color = cizimCam);
    switch (urunId) {
      case 'kepenk' || 'seksiyonel':
        final adim = urunId == 'kepenk' ? 10.0 : r.height / max(3, (boy / 610).ceil());
        for (var y = r.top + adim; y < r.bottom - 2; y += adim) {
          c.drawLine(Offset(r.left, y), Offset(r.right, y), Paint()..color = const Color(0xFF94A3B8));
        }
        if (secim == 'Var') _kapi(c, r);
        if (urunId == 'kepenk' && secim != 'Kutusuz') c.drawRect(Rect.fromLTWH(r.left, r.top, r.width, min(30, r.height * 0.15)), Paint()..color = cizimKoyu);
      case 'kompozit' when secim != 'Yok':
        final g = secim.startsWith('Tüm') ? 1.0 : 0.45;
        final t = Rect.fromCenter(center: Offset(r.center.dx, r.top + r.height * 0.2), width: r.width * g, height: r.height * 0.18);
        c.drawRect(t, Paint()..color = Colors.white);
        c.drawRect(t, _ince);
        olcuYaz(c, 'Tabela', t.center);
      case 'sineklik':
        _sineklik(c, r.deflate(14));
      case 'kis_bahcesi' when secim == 'Ön':
        _kapi(c, r);
    }
    final en = enler.first;
    for (final (i, v) in dikey.indexed) {
      final x = r.left + r.width * v / en;
      c.drawLine(Offset(x, r.top), Offset(x, r.bottom), i == tutulan ? (Paint()..color = mavi..strokeWidth = 5) : kalin);
    }
    c.drawRect(r, _profil);
    final xs = [0, ...dikey, en];
    for (var i = 0; i + 1 < xs.length; i++) {
      olcuYaz(c, '${xs[i + 1] - xs[i]}', Offset(r.left + r.width * (xs[i] + xs[i + 1]) / 2 / en, r.bottom));
    }
    olcuYaz(c, '$boy', Offset(r.left, r.center.dy), aci: dikYazi);
    if (urunId == 'kis_bahcesi' && secim != 'Yok' && secim != 'Ön') olcuYaz(c, 'Kapı: $secim cephede', Offset(r.center.dx, r.top + 24));
  }

  void _kapi(Canvas c, Rect r) {
    final k = Rect.fromLTRB(r.center.dx - r.width * 0.12, r.bottom - r.height * 0.8, r.center.dx + r.width * 0.12, r.bottom);
    c.drawRect(k, Paint()..color = Colors.white);
    c.drawRect(k, _ince);
    c.drawCircle(Offset(k.right - 8, k.center.dy), 3, Paint()..color = mavi);
  }

  void _sineklik(Canvas c, Rect r) {
    void ok(Offset a, Offset b) {
      final d = (b - a) / (b - a).distance * 10, n = Offset(-d.dy, d.dx) * 0.6;
      c.drawPath(Path()..addPolygon([a, b, b - d + n, b, b - d - n], false), _ince);
    }

    if (secim.startsWith('Menteşeli')) {
      c.drawPath(Path()..addPolygon([r.topRight, r.centerLeft, r.bottomRight], false), _ince);
    } else if (secim.startsWith('Sürme')) {
      ok(Offset(r.left + r.width * 0.2, r.center.dy), Offset(r.right - r.width * 0.2, r.center.dy));
    } else if (secim.startsWith('Stor')) {
      ok(Offset(r.center.dx, r.top + r.height * 0.15), Offset(r.center.dx, r.bottom - r.height * 0.15));
    } else {
      c.drawPath(Path()..addPolygon([for (var i = 0; i <= 12; i++) Offset(r.left + r.width * i / 12, r.center.dy + (i.isEven ? 14 : -14))], false), _ince);
    }
  }

  @override
  bool shouldRepaint(_SistemCizici o) => true;
}
