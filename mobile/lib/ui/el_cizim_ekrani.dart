import 'dart:math';

import 'package:flutter/material.dart';

import '../domain/el_cizimi.dart';
import '../domain/hesap.dart';
import 'kalem_ekrani.dart' show kanatSembolu;
import 'tema.dart';

/// Çizim ekranından kalem ekranına dönen sonuç.
class ElCizimSonucu {
  const ElCizimSonucu({required this.taslak, required this.enMm, required this.boyMm, this.sagBoyMm, this.kirikEnMm, this.kirikBoyMm});
  final Taslak taslak;
  final int enMm, boyMm;
  final int? sagBoyMm, kirikEnMm, kirikBoyMm;
}

/// Usta pencereyi parmakla, kalemle ya da fareyle çizer; çizgiler kendiliğinden
/// düzelir. Kayda dokunup ölçü yazılır, bölmeye dokunup kanat seçilir.
class ElCizimEkrani extends StatefulWidget {
  const ElCizimEkrani({super.key, required this.kalem});
  final Kalem kalem;

  @override
  State<ElCizimEkrani> createState() => _ElCizimEkraniState();
}

typedef _Durum = ({Taslak? taslak, Rect? cerceve, List<Cizgi> cizgiler, String sag, String kirikEn, String kirikBoy});

class _ElCizimEkraniState extends State<ElCizimEkrani> {
  late final _en = TextEditingController(text: '${widget.kalem.enMm}');
  late final _boy = TextEditingController(text: '${widget.kalem.boyMm}');
  late final _sag = TextEditingController(text: '${widget.kalem.sagBoy}');
  late final _kirikEn = TextEditingController(text: '${widget.kalem.kirikEn.round()}');
  late final _kirikBoy = TextEditingController(text: '${widget.kalem.kirikBoy.round()}');

  late final List<String> _kanatAdlari = _secenekler('Kanat');
  late final bool _formVar = _secenekler('Form').isNotEmpty;

  /// Çizimde kanat işareti yoksa kalemde seçili olan tip geçerlidir.
  late final String _kalemKanadi = widget.kalem.secimAdi('Kanat', '');

  Taslak? _taslak;
  Rect? _cerceve;
  List<Cizgi> _bekleyen = [];
  Cizgi? _aktif;
  int? _parmak;
  final List<_Durum> _gecmis = [];
  Size _alan = Size.zero;
  bool _tasima = false;
  (bool dikey, int sira)? _tutulan;
  String? _uyari;

  /// Usta eğim / kırık ölçüsünü kendi yazdıysa çizimdeki oran artık kullanılmaz.
  bool _sekilElle = true;

  int get _enMm => int.tryParse(_en.text) ?? 0;
  int get _boyMm => int.tryParse(_boy.text) ?? 0;
  int get _sagMm => int.tryParse(_sag.text) ?? 0;
  int get _kirikEnMm => int.tryParse(_kirikEn.text) ?? 0;
  int get _kirikBoyMm => int.tryParse(_kirikBoy.text) ?? 0;

  String? get _olcuHata => olcuHatasi(widget.kalem.urun.olcuTipi, int.tryParse(_en.text), int.tryParse(_boy.text), 1);

  String? get _hata {
    final o = _olcuHata;
    final t = _taslak;
    if (o != null || t == null) return o;
    if (!t.dikey.gecerli(_enMm) || !t.yatay.gecerli(_boyMm)) return 'Kayıt ölçüsü çerçevenin dışında kalıyor, kayda dokunup düzelt.';
    if (t.sagOran != null && olcuHatasi(widget.kalem.urun.olcuTipi, _enMm, _sagMm, 1) != null) return 'Sağ yüksekliği kontrol et.';
    if (t.kirikKose != 0 && (_kirikEnMm <= 0 || _kirikBoyMm <= 0 || _kirikEnMm * (t.kirikKose == 3 ? 2 : 1) > _enMm || _kirikBoyMm >= _boyMm)) return 'Kırık köşe ölçüsünü kontrol et.';
    return null;
  }

  List<String> _secenekler(String grup) => [for (final g in widget.kalem.urun.gruplar.where((g) => g.ad == grup)) ...g.secenekler.map((s) => s.ad)];

  @override
  void initState() {
    super.initState();
    final k = widget.kalem;
    if (k.dikeyKayit == 0 && k.yatayKayit == 0 && k.kirikKose == 0 && !k.egimliMi) return;
    // Şekli olan poz boş sayfayla değil, kendi çizimiyle açılır.
    Eksen eksen(List<int> olculer, List<double> konumlar) => olculer.isEmpty ? Eksen.esit(konumlar.length) : Eksen.mm(konumlar.map((v) => v.round()));
    _taslak = Taslak(
      dikey: eksen(k.dikeyOlculer, k.dikeyKonumlar),
      yatay: eksen(k.yatayOlculer, k.yatayKonumlar),
      izgara: k.izgara,
      kirikKose: k.kirikKose,
      sagOran: k.egimliMi && k.boyMm > 0 ? k.sagBoy / k.boyMm : null,
      kanatYerleri: [
        if (k.kanatBolmeleri.isNotEmpty && k.enMm > 0 && k.boyMm > 0)
          for (final i in k.kanatlar)
            if (k.bolme(i) case (final l, final t, final r, final b)) (yer: Point((l + r) / 2 / k.enMm, (t + b) / 2 / k.boyMm), ad: k.kanatAdi(i)),
      ],
    );
  }

  @override
  void dispose() {
    for (final c in [_en, _boy, _sag, _kirikEn, _kirikBoy]) {
      c.dispose();
    }
    super.dispose();
  }

  void _sakla() => _gecmis.add((taslak: _taslak, cerceve: _cerceve, cizgiler: [..._bekleyen], sag: _sag.text, kirikEn: _kirikEn.text, kirikBoy: _kirikBoy.text));

  void _geriAl() => setState(() {
        final d = _gecmis.removeLast();
        _taslak = d.taslak;
        _cerceve = d.cerceve;
        _bekleyen = d.cizgiler;
        _uyari = null;
        _sag.text = d.sag;
        _kirikEn.text = d.kirikEn;
        _kirikBoy.text = d.kirikBoy;
      });

  void _temizle() => setState(() {
        _sakla();
        _taslak = null;
        _cerceve = null;
        _bekleyen = [];
        _uyari = null;
      });

  void _degistir(Taslak t) => setState(() {
        _sakla();
        _taslak = t;
        _uyari = null;
      });

  /// Eğim ve kırık köşe ölçülerini çizimdeki orandan üretir; en ya da boy değişince yenilenir.
  void _sekilOlcusu() {
    final t = _taslak;
    if (t == null || _sekilElle || _olcuHata != null) return;
    int on(double v) => (v / 10).round() * 10;
    if (t.sagOran != null) _sag.text = '${on(_boyMm * t.sagOran!)}';
    if (t.kirikKose != 0) {
      _kirikEn.text = '${on(_enMm * t.kirikEnOran)}';
      _kirikBoy.text = '${on(_boyMm * t.kirikBoyOran)}';
    }
  }

  /// Pencere boyutu değişirse çizim de aynı oranda taşınır.
  void _alanDegisti(Size yeni) {
    final eski = _alan;
    _alan = yeni;
    if (_cerceve == null) {
      if (_taslak == null || _olcuHata != null) return;
      final h = _taslak!.sagOran == null ? _boyMm : max(_boyMm, _sagMm);
      final o = min((yeni.width - 80) / _enMm, (yeni.height - 80) / h);
      _cerceve = Rect.fromCenter(center: yeni.center(Offset.zero), width: _enMm * o, height: h * o);
    } else if (!eski.isEmpty && eski != yeni) {
      final fx = yeni.width / eski.width, fy = yeni.height / eski.height;
      final c = _cerceve!;
      _cerceve = Rect.fromLTRB(c.left * fx, c.top * fy, c.right * fx, c.bottom * fy);
      _bekleyen = [for (final z in _bekleyen) [for (final p in z) Point(p.x * fx, p.y * fy)]];
    }
  }

  void _basla(PointerDownEvent e) {
    if (_parmak != null) return;
    FocusScope.of(context).unfocus();
    _parmak = e.pointer;
    if (_tasima) {
      _tutulan = _kayitBul(e.localPosition);
      if (_tutulan != null) _sakla();
    }
    setState(() => _aktif = [Point(e.localPosition.dx, e.localPosition.dy)]);
  }

  void _surukle(PointerMoveEvent e) {
    if (e.pointer != _parmak) return;
    setState(() {
      _aktif!.add(Point(e.localPosition.dx, e.localPosition.dy));
      if (_tutulan case (final dikey, final sira) when _aktifUzunluk > 8) _tasi(dikey, sira, e.localPosition);
    });
  }

  double get _aktifUzunluk => _aktif!.map((p) => p.distanceTo(_aktif!.first)).reduce(max);

  void _tasi(bool dikey, int sira, Offset yer) {
    final t = _taslak!, c = _cerceve!;
    final boyut = dikey ? _enMm : _boyMm;
    final eksen = t.eksen(dikey);
    final k = [0, ...eksen.konumlar(boyut), boyut];
    // Komşu kaydın üstüne binmez (en az 50 mm).
    final alt = k[sira] + 50, ust = k[sira + 2] - 50;
    if (ust < alt) return;
    final oran = dikey ? (yer.dx - c.left) / c.width : (yer.dy - c.top) / c.height;
    _taslak = t.kayitTasi(dikey, sira, ((oran * boyut / 10).round() * 10).clamp(alt, ust), boyut);
  }

  void _birak() {
    _aktif = null;
    _parmak = null;
    _tutulan = null;
  }

  void _iptal(PointerCancelEvent e) {
    if (e.pointer == _parmak) setState(_birak);
  }

  void _bitir(PointerUpEvent e) {
    if (e.pointer != _parmak) return;
    final c = _aktif!, tutulan = _tutulan, dokunus = _aktifUzunluk <= 8;
    setState(_birak);
    if (dokunus) {
      if (tutulan != null) _gecmis.removeLast();
      _dokun(e.localPosition);
      return;
    }
    if (_tasima || _olcuHata != null) return;
    setState(() {
      _sakla();
      _uyari = null;
      if (_taslak == null) {
        _bekleyen = [..._bekleyen, c];
        final b = cerceveBul(_bekleyen, en: _enMm, boy: _boyMm, kanatAdlari: _kanatAdlari, formVar: _formVar);
        if (b == null) return;
        final (r, y) = b;
        final t = y.taslak;
        _cerceve = Rect.fromLTRB(r.left, r.top, r.right, r.bottom);
        _taslak = t;
        _uyari = y.uyari;
        _bekleyen = [];
        _sekilElle = false;
        _sekilOlcusu();
      } else {
        final r = _cerceve!;
        final y = cizgiEkle(_taslak!, Rectangle(r.left, r.top, r.width, r.height), c, en: _enMm, boy: _boyMm, kanatAdlari: _kanatAdlari, bekleyen: _bekleyen);
        _taslak = y.taslak;
        _uyari = y.uyari;
        _bekleyen = y.anlasildi ? [] : [..._bekleyen, c];
      }
    });
  }

  /// Noktanın sütunu ([dikey]) ya da satırı.
  int _bolmeSirasi(bool dikey, Offset p) {
    final c = _cerceve!, t = _taslak!;
    final o = dikey ? (p.dx - c.left) / c.width * _enMm : (p.dy - c.top) / c.height * _boyMm;
    return t.eksen(dikey).konumlar(dikey ? _enMm : _boyMm).where((v) => v < o).length;
  }

  (bool, int)? _kayitBul(Offset p) {
    final t = _taslak, c = _cerceve;
    if (t == null || c == null || _olcuHata != null || !c.inflate(16).contains(p)) return null;
    (bool, int)? bulunan;
    var enYakin = 18.0;
    void bak(bool dikey, List<int> k, double Function(int) uzaklik) {
      final bolme = _bolmeSirasi(!dikey, p);
      for (var i = 0; i < k.length; i++) {
        if (t.izgara.varMi(dikey, i, bolme) && uzaklik(k[i]) < enYakin) (enYakin, bulunan) = (uzaklik(k[i]), (dikey, i));
      }
    }

    bak(true, t.dikey.konumlar(_enMm), (v) => (c.left + c.width * v / _enMm - p.dx).abs());
    bak(false, t.yatay.konumlar(_boyMm), (v) => (c.top + c.height * v / _boyMm - p.dy).abs());
    return bulunan;
  }

  void _dokun(Offset p) {
    final t = _taslak, c = _cerceve;
    if (t == null || c == null || _olcuHata != null) return;
    if (_kayitBul(p) case (final dikey, final sira)) {
      _kayitDuzenle(dikey, sira, _bolmeSirasi(!dikey, p));
    } else if (c.contains(p) && _kanatAdlari.isNotEmpty) {
      _kanatSec(Point((p.dx - c.left) / c.width, (p.dy - c.top) / c.height));
    }
  }

  Future<void> _kayitDuzenle(bool dikey, int sira, int bolme) async {
    final t = _taslak!;
    final boyut = dikey ? _enMm : _boyMm;
    final k = [0, ...t.eksen(dikey).konumlar(boyut), boyut];
    final mm = await showDialog<int>(
      context: context,
      builder: (_) => _KayitPenceresi(dikey: dikey, mm: k[sira + 1], alt: k[sira] + 1, ust: k[sira + 2] - 1, parcali: t.izgara.parcalar(dikey, sira).length > 1),
    );
    if (mm == null || !mounted) return;
    if (mm == _KayitPenceresi.parcaSil) {
      final yeni = t.parcaSil(dikey, sira, bolme);
      if (yeni == null) {
        setState(() => _uyari = 'Bu parçaya başka kayıt dayanıyor, önce onu sil.');
      } else {
        _degistir(yeni);
      }
      return;
    }
    _degistir(mm == _KayitPenceresi.sil ? t.kayitSil(dikey, sira) : t.kayitTasi(dikey, sira, mm, boyut));
  }

  Future<void> _kanatSec(Point<double> yer) async {
    final t = _taslak!;
    final i = t.bolmeBul(yer, _enMm, _boyMm);
    final kanatlar = t.kanatlar(_enMm, _boyMm);
    final dolu = kanatlar.containsKey(i);
    final secim = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Bu bölmenin kanadı', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final ad in _kanatAdlari) ChoiceChip(label: Text(ad), selected: dolu && ad == (kanatlar[i] ?? _kalemKanadi), onSelected: (_) => Navigator.pop(c, ad)),
              if (dolu && kanatlar.length > 1) ActionChip(key: const Key('kanat_kaldir'), avatar: const Icon(Icons.close, size: 16), label: const Text('Bu bölmeden kaldır'), onPressed: () => Navigator.pop(c, '')),
            ]),
          ]),
        ),
      ),
    );
    if (secim == null || !mounted) return;
    _degistir(secim.isEmpty ? t.kanatKaldir(i, _enMm, _boyMm) : t.kanatKoy(i, secim, _enMm, _boyMm));
  }

  void _kullan() {
    final t = _taslak!;
    Navigator.pop(
      context,
      ElCizimSonucu(
        taslak: t,
        enMm: _enMm,
        boyMm: _boyMm,
        sagBoyMm: t.sagOran == null ? null : _sagMm,
        kirikEnMm: t.kirikKose == 0 ? null : _kirikEnMm,
        kirikBoyMm: t.kirikKose == 0 ? null : _kirikBoyMm,
      ),
    );
  }

  String get _ipucu {
    if (_taslak == null) return _bekleyen.isEmpty ? 'Pencerenin dış çerçevesini parmağınla çiz.' : 'Çerçeveyi tamamla: dört kenar da kapanınca kendiliğinden düzelir.';
    if (_bekleyen.isNotEmpty) return 'Bu çizgi anlaşılmadı. Kanat üçgeniyse diğer yarısını çiz, değilse geri al.';
    if (_tasima) return 'Kaydı tutup sürükle. Ölçü yazmak için kayda dokun.';
    return 'Kayıt için düz çizgi, kanat için üçgen (◁ ▷ △), sürme için ok çiz. Değiştirmek için üstüne dokun.';
  }

  @override
  Widget build(BuildContext context) {
    final t = _taslak, hata = _hata;
    Widget sayi(String ad, TextEditingController c, String key) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: TextField(key: Key(key), controller: c, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: ad, isDense: true), onChanged: (_) => setState(() {
                  if (c == _en || c == _boy) {
                    _sekilOlcusu();
                  } else {
                    _sekilElle = true;
                  }
                })),
          ),
        );
    return Scaffold(
      // Klavye açılınca çizim alanı küçülüp çizim kaymasın.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('Elle çiz'), actions: [
        IconButton(key: const Key('ciz_geri'), tooltip: 'Geri al', onPressed: _gecmis.isEmpty ? null : _geriAl, icon: const Icon(Icons.undo)),
        IconButton(key: const Key('ciz_temizle'), tooltip: 'Temizle', onPressed: t == null && _bekleyen.isEmpty ? null : _temizle, icon: const Icon(Icons.delete_outline)),
      ]),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(children: [
              sayi('En (mm)', _en, 'ciz_en'),
              sayi(t?.sagOran == null ? 'Boy (mm)' : 'Sol boy (mm)', _boy, 'ciz_boy'),
              if (t?.sagOran != null) sayi('Sağ boy (mm)', _sag, 'ciz_sag'),
            ]),
          ),
          if (t != null && t.kirikKose != 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(children: [sayi('Kırık yatay (mm)', _kirikEn, 'ciz_kirik_en'), sayi('Kırık dikey (mm)', _kirikBoy, 'ciz_kirik_boy')]),
            ),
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
              child: LayoutBuilder(builder: (_, k) {
                _alanDegisti(k.biggest);
                return Listener(
                  key: const Key('ciz_alan'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _basla,
                  onPointerMove: _surukle,
                  onPointerUp: _bitir,
                  onPointerCancel: _iptal,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _TaslakCizimi(
                        taslak: _olcuHata == null ? t : null,
                        cerceve: _cerceve,
                        cizgiler: [..._bekleyen, if (_aktif != null && !_tasima) _aktif!],
                        en: _enMm,
                        boy: _boyMm,
                        sag: _sagMm,
                        kirikEn: _kirikEnMm,
                        kirikBoy: _kirikBoyMm,
                        kanat: _kalemKanadi,
                        tutulan: _tutulan,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              SegmentedButton<bool>(
                key: const Key('ciz_mod'),
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, icon: Icon(Icons.draw), label: Text('Çiz')),
                  ButtonSegment(value: true, icon: Icon(Icons.open_with), label: Text('Taşı')),
                ],
                selected: {_tasima},
                onSelectionChanged: (s) => setState(() => _tasima = s.first),
              ),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(key: const Key('ciz_kullan'), onPressed: t == null || hata != null ? null : _kullan, child: const Text('Kullan'))),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _KayitPenceresi extends StatefulWidget {
  const _KayitPenceresi({required this.dikey, required this.mm, required this.alt, required this.ust, required this.parcali});
  static const sil = -1, parcaSil = -2;
  final bool dikey, parcali;
  final int mm, alt, ust;

  @override
  State<_KayitPenceresi> createState() => _KayitPenceresiState();
}

class _KayitPenceresiState extends State<_KayitPenceresi> {
  late final _c = TextEditingController(text: '${widget.mm}');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = int.tryParse(_c.text);
    final gecerli = v != null && v >= widget.alt && v <= widget.ust;
    return AlertDialog(
      title: Text(widget.dikey ? 'Dikey kayıt' : 'Yatay kayıt'),
      content: TextField(
        key: const Key('kayit_mm'),
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: widget.dikey ? 'Soldan (mm)' : 'Üstten (mm)', errorText: gecerli ? null : '${widget.alt}–${widget.ust} mm olmalı'),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(key: const Key('kayit_sil'), onPressed: () => Navigator.pop(context, _KayitPenceresi.sil), child: const Text('Kaydı sil')),
        if (widget.parcali) TextButton(key: const Key('parca_sil'), onPressed: () => Navigator.pop(context, _KayitPenceresi.parcaSil), child: const Text('Bu parçayı sil')),
        FilledButton(key: const Key('kayit_tamam'), onPressed: gecerli ? () => Navigator.pop(context, v) : null, child: const Text('Tamam')),
      ],
    );
  }
}

class _TaslakCizimi extends CustomPainter {
  _TaslakCizimi({required this.taslak, required this.cerceve, required this.cizgiler, required this.en, required this.boy, required this.sag, required this.kirikEn, required this.kirikBoy, required this.kanat, required this.tutulan});
  final Taslak? taslak;
  final Rect? cerceve;
  final List<Cizgi> cizgiler;
  final int en, boy, sag, kirikEn, kirikBoy;
  final String kanat;
  final (bool, int)? tutulan;

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = kart);
    final kare = Paint()..color = cizgi..strokeWidth = 0.6;
    for (var x = 0.0; x < s.width; x += 24) {
      c.drawLine(Offset(x, 0), Offset(x, s.height), kare);
    }
    for (var y = 0.0; y < s.height; y += 24) {
      c.drawLine(Offset(0, y), Offset(s.width, y), kare);
    }
    if (taslak != null && cerceve != null) _pencere(c, taslak!, cerceve!);
    final kalem = Paint()
      ..color = mavi
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final z in cizgiler) {
      c.drawPath(Path()..addPolygon([for (final p in z) Offset(p.x, p.y)], false), kalem);
    }
  }

  void _pencere(Canvas c, Taslak t, Rect r) {
    const koyu = Color(0xFF334155);
    final yuksek = max(boy, sag);
    final solY = t.sagOran == null ? r.top : r.bottom - r.height * boy / yuksek;
    final sagY = t.sagOran == null ? r.top : r.bottom - r.height * sag / yuksek;
    final kx = r.width * (kirikEn / en).clamp(0, 1), ky = r.height * (kirikBoy / boy).clamp(0, 1);
    final dis = Path()
      ..addPolygon([
        if (t.kirikKose & 1 != 0) ...[Offset(r.left, r.top + ky), Offset(r.left + kx, r.top)] else Offset(r.left, solY),
        if (t.kirikKose & 2 != 0) ...[Offset(r.right - kx, r.top), Offset(r.right, r.top + ky)] else Offset(r.right, sagY),
        r.bottomRight,
        r.bottomLeft,
      ], true);
    c.drawPath(dis, Paint()..color = const Color(0xFFDCEEF8));

    c.save();
    c.clipPath(dis);
    final secili = t.kanatlar(en, boy);
    if (secili.isEmpty) secili[t.izgara.temsilci(t.yatay.adet * t.izgara.sutun)] = null;
    for (final MapEntry(key: i, value: ad) in secili.entries) {
      final kanat = ad ?? this.kanat;
      final b = t.bolme(i, en, boy);
      final kr = Rect.fromLTWH(r.left + b.left * r.width, r.top + b.top * r.height, b.width * r.width, b.height * r.height).deflate(6);
      if (kr.width < 12 || kr.height < 12) continue;
      if (!kanat.startsWith('Sabit')) c.drawRect(kr, Paint()..color = koyu..style = PaintingStyle.stroke..strokeWidth = 1.5);
      kanatSembolu(c, kr, kanat, Paint()..color = mavi..style = PaintingStyle.stroke..strokeWidth = 1.5);
    }
    final dikey = t.dikey.konumlar(en), yatay = t.yatay.konumlar(boy);
    Paint kayit(bool d, int i) => Paint()..color = tutulan == (d, i) ? mavi : koyu..strokeWidth = 6;
    final xs = [0, ...dikey, en], ys = [0, ...yatay, boy];
    double x(int mm) => r.left + r.width * mm / en;
    double y(int mm) => r.top + r.height * mm / boy;
    for (var i = 0; i < dikey.length; i++) {
      for (final b in t.izgara.parcalar(true, i)) {
        c.drawLine(Offset(x(dikey[i]), y(ys[b])), Offset(x(dikey[i]), y(ys[b + 1])), kayit(true, i));
      }
    }
    for (var i = 0; i < yatay.length; i++) {
      for (final b in t.izgara.parcalar(false, i)) {
        c.drawLine(Offset(x(xs[b]), y(yatay[i])), Offset(x(xs[b + 1]), y(yatay[i])), kayit(false, i));
      }
    }
    c.restore();
    c.drawPath(dis, Paint()..color = koyu..style = PaintingStyle.stroke..strokeWidth = 8..strokeJoin = StrokeJoin.miter);

    // Bölme ölçüleri: toplamları her zaman en ve boya eşittir.
    for (var i = 0; i + 1 < xs.length; i++) {
      _olcu(c, '${xs[i + 1] - xs[i]}', Offset(r.left + r.width * (xs[i] + xs[i + 1]) / 2 / en, r.bottom), false);
    }
    // Eğimlide tek bir üst hizası olmadığından satır ölçüsü yalnız düz üstte yazılır.
    if (t.sagOran == null) {
      for (var i = 0; i + 1 < ys.length; i++) {
        _olcu(c, '${ys[i + 1] - ys[i]}', Offset(r.left, r.top + r.height * (ys[i] + ys[i + 1]) / 2 / boy), true);
      }
    } else {
      _olcu(c, '$boy', Offset(r.left, (solY + r.bottom) / 2), true);
      _olcu(c, '$sag', Offset(r.right, (sagY + r.bottom) / 2), true);
    }
  }

  void _olcu(Canvas c, String yazi, Offset yer, bool dik) {
    final tp = TextPainter(text: TextSpan(text: yazi, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))), textDirection: TextDirection.ltr)..layout();
    c.save();
    c.translate(yer.dx, yer.dy);
    if (dik) c.rotate(-pi / 2);
    final kutu = Rect.fromCenter(center: Offset.zero, width: tp.width + 10, height: tp.height + 2);
    c.drawRRect(RRect.fromRectAndRadius(kutu, const Radius.circular(6)), Paint()..color = Colors.white);
    c.drawRRect(RRect.fromRectAndRadius(kutu, const Radius.circular(6)), Paint()..color = cizgi..style = PaintingStyle.stroke);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
    tp.dispose();
  }

  @override
  bool shouldRepaint(_TaslakCizimi o) => true;
}
