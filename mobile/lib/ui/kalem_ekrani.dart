import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'el_cizim_ekrani.dart';
import 'foto_ekrani.dart';
import 'sistem_cizim_ekrani.dart';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import '../domain/ayarlar.dart';
import '../domain/el_cizimi.dart' show camDagit, cizimGrubu;
import '../domain/hesap.dart';
import '../domain/izgara.dart';
import '../domain/katalog.dart';
import '../domain/ral.dart';
import '../state/uygulama.dart';
import 'seri_secici.dart';
import 'tema.dart';

const _renkHex = {
  'Beyaz': Color(0xFFF1F5F9),
  'Antrasit': Color(0xFF374151),
  'Siyah': Color(0xFF0A0A0A),
  'Bronz': Color(0xFF8B6B4A),
  'Tekstür (mat dokulu)': Color(0xFF3F3F46),
  'Eloksal naturel': Color(0xFFB8BCC2),
  'Eloksal bronz': Color(0xFF6B5134),
  'Ahşap desen: Altın meşe': Color(0xFFB07A3B),
  'Ahşap desen: Ceviz': Color(0xFF5C3A21),
  'Ahşap desen: Maun': Color(0xFF6B2E1F),
  'Ahşap desen: Koyu meşe': Color(0xFF4A3222),
  'Ahşap desen: Antrasit ahşap': Color(0xFF33302E),
};

/// Çizimin hemen altında simgeyle seçilen gruplar (kanat ve kayıt).
const _simgeli = {
  'Kanat': [''],
  'Form': ['▭', '⏢', '◸', '◹', '⬠'],
};

/// Sekme olarak gösterilen gruplar.
const _sekmeli = {'Cam', 'Cam rengi', 'Renk'};

class _Sekmeler extends StatelessWidget {
  const _Sekmeler({required this.gruplar, required this.sec, required this.degisti});
  final List<SecenekGrubu> gruplar;
  final Map<String, int> sec;
  final VoidCallback degisti;

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: gruplar.length,
        child: Card(
          child: Column(children: [
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [for (final g in gruplar) Tab(key: Key('sekme_${g.ad}'), text: '${g.ad}: ${g.secenekler[(sec[g.ad] ?? 0).clamp(0, g.secenekler.length - 1)].ad}')],
            ),
            SizedBox(
              height: 150,
              child: TabBarView(children: [
                for (final g in gruplar)
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(10),
                    child: Wrap(spacing: 6, runSpacing: 6, children: [
                      for (var i = 0; i < g.secenekler.length; i++)
                        ChoiceChip(
                          label: Text(g.secenekler[i].ad),
                          selected: (sec[g.ad] ?? 0) == i,
                          onSelected: (_) {
                            sec[g.ad] = i;
                            degisti();
                          },
                        ),
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
      );
}

/// 3. adım: seçenekler, ölçü ve anlık fiyat.
class KalemEkrani extends StatefulWidget {
  const KalemEkrani({super.key, required this.u, required this.urun, this.mevcut});
  final Uygulama u;
  final Urun urun;
  final Kalem? mevcut;

  @override
  State<KalemEkrani> createState() => _KalemEkraniState();
}

class _KalemEkraniState extends State<KalemEkrani> {
  late final Map<String, int> _sec = {...?widget.mevcut?.secimler};
  late final _etiket = TextEditingController(text: widget.mevcut?.etiket ?? 'Poz ${widget.u.kalemler.length + 1}');
  late final _en = TextEditingController(text: '${widget.mevcut?.enMm ?? 1500}');
  late final _boy = TextEditingController(text: '${widget.mevcut?.boyMm ?? 1200}');
  late final _adet = TextEditingController(text: '${widget.mevcut?.adet ?? 1}');
  late final _ral = TextEditingController(text: widget.mevcut?.ralKodu ?? '');
  late final _ozel = TextEditingController(
      text: widget.mevcut?.ozelFiyatKurus == null ? '' : '${widget.mevcut!.ozelFiyatKurus! ~/ 100}');

  late final _duvar = TextEditingController(text: widget.mevcut?.arkaDuvarMm?.toString() ?? '');
  late final _ucgen = TextEditingController(text: widget.mevcut?.arkaUcgenMm?.toString() ?? '');

  late int _dikey = widget.mevcut?.dikeyKayit ?? 0;
  late int _yatay = widget.mevcut?.yatayKayit ?? 0;
  late final List<int> _kanatlar = [...?widget.mevcut?.kanatBolmeleri];
  late Map<int, String> _kanatTipleri = {...?widget.mevcut?.kanatTipleri};
  late List<Eksik> _eksikDikey = [...?widget.mevcut?.eksikDikey];
  late List<Eksik> _eksikYatay = [...?widget.mevcut?.eksikYatay];
  late String? _seriId = widget.mevcut?.seriId;
  late final _kx = TextEditingController(text: widget.mevcut?.dikeyOlculer.join(', ') ?? '');
  late final _ky = TextEditingController(text: widget.mevcut?.yatayOlculer.join(', ') ?? '');
  late final _aci = TextEditingController(text: '${widget.mevcut?.aciDerece ?? 90}');
  late final _sagBoy = TextEditingController(text: widget.mevcut?.sagBoyMm?.toString() ?? '');
  late final _kirikEn = TextEditingController(text: widget.mevcut?.kirikEnMm?.toString() ?? '');
  late final _kirikBoy = TextEditingController(text: widget.mevcut?.kirikBoyMm?.toString() ?? '');
  late final _en2 = TextEditingController(text: '${widget.mevcut?.en2Mm ?? 1000}');
  late final _en3 = TextEditingController(text: '${widget.mevcut?.en3Mm ?? 1000}');
  late final _altSabit = TextEditingController(text: '${widget.mevcut?.altSabitMm ?? 400}');
  late final _ustSabit = TextEditingController(text: '${widget.mevcut?.ustSabitMm ?? 400}');
  late final _orta = TextEditingController(text: '${widget.mevcut?.ortaKayitMm ?? 1000}');
  double _kisAci = 0.5;
  double _aci3d = -0.35;
  bool _uc3Acik = false;
  late final _yeniId = DateTime.now().microsecondsSinceEpoch.toString();
  final _cizimKey = GlobalKey();

  Future<Uint8List?> _cizimPng() async {
    final b = _cizimKey.currentContext?.findRenderObject();
    if (b is! RenderRepaintBoundary) return null;
    final img = await b.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  Future<void> _fotodaGoster() async {
    final kaynak = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera), title: const Text('Fotoğraf çek'), onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library), title: const Text('Galeriden seç'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ]),
      ),
    );
    if (kaynak == null) return;
    final x = await ImagePicker().pickImage(source: kaynak, maxWidth: 1600);
    if (x == null) return;
    final foto = await x.readAsBytes();
    final cizim = await _cizimPng();
    if (cizim == null || !mounted) return;
    final sonuc = await Navigator.push<Uint8List>(context, MaterialPageRoute(builder: (_) => FotoEkrani(foto: foto, cizim: cizim)));
    if (sonuc == null || !mounted) return;
    widget.u.cizimler['${_kalem().id}_foto'] = sonuc;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fotoğraflı görünüm teklife eklenecek.')));
  }

  /// Usta pencereyi elle çizer; düzeltilmiş şekil ve ölçüler bu ekrana yazılır.
  Future<void> _elleCiz() async {
    final s = await Navigator.push<ElCizimSonucu>(context, MaterialPageRoute(builder: (_) => ElCizimEkrani(kalem: _kalem())));
    if (s == null || !mounted) return;
    final t = s.taslak;
    void sec(String grup, bool Function(String) uygun) {
      final i = urun.gruplar.where((g) => g.ad == grup).firstOrNull?.secenekler.indexWhere((o) => uygun(o.ad)) ?? -1;
      if (i >= 0) _sec[grup] = i;
    }

    setState(() {
      _en.text = '${s.enMm}';
      _boy.text = '${s.boyMm}';
      _dikey = t.dikey.adet;
      _yatay = t.yatay.adet;
      _kx.text = t.dikey.olculer(s.enMm).join(', ');
      _ky.text = t.yatay.olculer(s.boyMm).join(', ');
      _eksikDikey = t.izgara.eksikDikey.toList();
      _eksikYatay = t.izgara.eksikYatay.toList();
      final kanatlar = t.kanatlar(s.enMm, s.boyMm);
      _kanatlar
        ..clear()
        ..addAll(kanatlar.keys);
      final form = t.sagOran != null ? 'Eğimli' : const ['Düz', 'Kırık köşe (sol', 'Kırık köşe (sağ', 'Kırık köşe (iki'][t.kirikKose];
      sec('Form', (ad) => ad.startsWith(form));
      // Tipler karışıksa fiyat en yüksek katsayılı kanattan hesaplanır.
      final once = _kalem().secimAdi('Kanat', '');
      final tipler = {for (final e in kanatlar.entries) e.key: e.value ?? once};
      final ana = _enPahaliKanat(tipler.values);
      if (ana != null) sec('Kanat', (ad) => ad == ana);
      _kanatTipleri = {for (final e in tipler.entries) if (e.value != ana) e.key: e.value};
      if (s.sagBoyMm != null) _sagBoy.text = '${s.sagBoyMm}';
      if (s.kirikEnMm != null) _kirikEn.text = '${s.kirikEnMm}';
      if (s.kirikBoyMm != null) _kirikBoy.text = '${s.kirikBoyMm}';
    });
  }

  /// Cam balkon, küpeşte, kepenk vb.: çizilen şekil ve ölçüler bu ekrana yazılır.
  Future<void> _elleCizSistem() async {
    final s = await Navigator.push<SistemCizimSonucu>(context, MaterialPageRoute(builder: (_) => SistemCizimEkrani(kalem: _kalem())));
    if (s == null || !mounted) return;
    setState(() {
      for (final (i, c) in [_en, _en2, _en3].indexed) {
        if (i < s.enler.length) c.text = '${s.enler[i]}';
      }
      if (s.boyMm != null) _boy.text = '${s.boyMm}';
      if (s.onYukMm != null) _onYuk.text = '${s.onYukMm}';
      if (urun.olcuTipi == OlcuTipi.camSistem && urun.id != 'giyotin') _camAdedi.text = s.camAdedi?.toString() ?? '';
      if (s.kutuYerleri != null) _kx.text = s.kutuYerleri!.join(', ');
      if (s.secim != null) _sec[cizimGrubu(urun.id)!] = s.secim!;
    });
  }

  /// Sayaçla kayıt eklenip çıkarılınca bölmeler yeniden dizilir: kayıtlar tam boy olur.
  void _kayitSayisi(VoidCallback degistir) => setState(() {
        degistir();
        _eksikDikey = [];
        _eksikYatay = [];
        _kanatTipleri = {};
      });

  String? _enPahaliKanat(Iterable<String> adlar) {
    final g = urun.gruplar.where((g) => g.ad == 'Kanat').firstOrNull;
    double katsayi(Secenek s) => widget.u.ayarlar.katsayilar['${urun.id}|Kanat|${s.ad}'] ?? s.katsayi;
    Secenek? en;
    for (final ad in adlar) {
      final s = g?.secenekler.where((s) => s.ad == ad).firstOrNull;
      if (s != null && (en == null || katsayi(s) > katsayi(en) || katsayi(s) == katsayi(en) && s.ekKurus > en.ekKurus)) en = s;
    }
    return en?.ad;
  }

  /// Çizimi PNG olarak saklar (teklif PDF'inde müşteriye gösterilir).
  Future<void> _cizimSakla(String id) async {
    try {
      final b = _cizimKey.currentContext?.findRenderObject();
      if (b is! RenderRepaintBoundary) return;
      final img = await b.toImage(pixelRatio: 2);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data != null) widget.u.cizimler[id] = data.buffer.asUint8List();
    } catch (_) {}
  }
  String _malzeme = 'Seçilen renk';
  static const _malzemeler = {'Seçilen renk': null, 'Eloksal (metalik)': Color(0xFFA8B0B8), 'Antrasit mat': Color(0xFF3F4650), 'Ahşap desen': Color(0xFF8B5A2B), 'Beyaz PVC': Color(0xFFE5E7EB), 'Bronz': Color(0xFF7C5A3A)};
  Color? get _malzemeRenk => _malzemeler[_malzeme];
  late final _onYuk = TextEditingController(text: '${widget.mevcut?.onYukMm ?? 2200}');
  late final _camAdedi = TextEditingController(text: widget.mevcut?.camAdedi?.toString() ?? '');

  static List<int> _liste(String t) => [for (final p in t.split(RegExp(r'[,; ]+'))) ?int.tryParse(p)];

  Urun get urun => widget.urun;

  bool get _aluminyum => aluminyumSecili(urun, _sec);

  /// Seçili yönetici serisi; malzeme değişince kendiliğinden devre dışı kalır.
  ProfilSeri? get _seri => urun.olcuTipi == OlcuTipi.dograma ? widget.u.ayarlar.seriBul(_seriId, aluminyum: _aluminyum) : null;

  Future<void> _seriSec(SecenekGrubu g) async {
    final s = await seriSec(
      context,
      seriler: urun.olcuTipi == OlcuTipi.dograma ? widget.u.ayarlar.aktifSeriler(aluminyum: _aluminyum) : const [],
      grup: g,
      seciliSeri: _seri?.id,
      seciliHazir: _sec[g.ad] ?? 0,
    );
    if (s == null || !mounted) return;
    setState(() {
      _seriId = s.seri?.id;
      if (s.hazir != null) _sec[g.ad] = s.hazir!;
    });
  }

  Kalem _kalem() => Kalem(
        id: widget.mevcut?.id ?? _yeniId,
        urun: urun,
        etiket: _etiket.text.trim().isEmpty ? 'Poz' : _etiket.text.trim(),
        enMm: int.tryParse(_en.text) ?? 0,
        boyMm: urun.olcuTipi == OlcuTipi.dogrusal ? (int.tryParse(_boy.text) ?? 1000) : (int.tryParse(_boy.text) ?? 0),
        adet: int.tryParse(_adet.text) ?? 0,
        secimler: _sec,
        ralKodu: _ral.text,
        seriId: _seri?.id,
        seriAd: _seri?.ad,
        arkaDuvarMm: int.tryParse(_duvar.text),
        dikeyKayit: _dikey,
        yatayKayit: _yatay,
        dikeyOlculer: _liste(_kx.text),
        yatayOlculer: _liste(_ky.text),
        aciDerece: int.tryParse(_aci.text),
        en2Mm: int.tryParse(_en2.text),
        en3Mm: int.tryParse(_en3.text),
        camAdedi: int.tryParse(_camAdedi.text),
        onYukMm: int.tryParse(_onYuk.text),
        altSabitMm: int.tryParse(_altSabit.text),
        ustSabitMm: int.tryParse(_ustSabit.text),
        ortaKayitMm: int.tryParse(_orta.text),
        kanatBolmeleri: List.of(_kanatlar),
        kanatTipleri: Map.of(_kanatTipleri),
        eksikDikey: List.of(_eksikDikey),
        eksikYatay: List.of(_eksikYatay),
        sagBoyMm: int.tryParse(_sagBoy.text),
        kirikEnMm: int.tryParse(_kirikEn.text),
        kirikBoyMm: int.tryParse(_kirikBoy.text),
        arkaUcgenMm: int.tryParse(_ucgen.text),
        ozelFiyatKurus: _ozel.text.trim().isEmpty ? null : ((double.tryParse(_ozel.text.replaceAll(',', '.')) ?? 0) * 100).round(),
      );

  /// Tüm sistemlerde 3D perspektif görünüm; yatay sürükleyince döner.
  Widget _uc3(Widget child) {
    if (urun.id == 'kis_bahcesi' || !_uc3Acik) return child;
    return Stack(children: [
      // Profil kalınlığı: çizimin koyulaştırılmış kopyaları arkaya dizilir.
      for (var z = 5; z >= 1; z--)
        Positioned.fill(
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()..setEntry(3, 2, 0.0015)..rotateY(_aci3d)..rotateX(0.12)..translateByDouble(0, 0, z * 3.0, 1),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(Color.lerp(_malzemeRenk ?? const Color(0xFF334155), Colors.black, 0.35)!.withValues(alpha: 0.9), BlendMode.srcIn),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      Positioned.fill(
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()..setEntry(3, 2, 0.0015)..rotateY(_aci3d)..rotateX(0.12),
          child: child,
        ),
      ),
      const Positioned(right: 6, top: 4, child: IgnorePointer(child: Text('↔ 3D döndür', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))))),
    ]);
  }

  Widget _metin(String l, TextEditingController c, String key) => Expanded(
        child: TextField(
          key: Key(key),
          controller: c,
          keyboardType: TextInputType.text,
          decoration: InputDecoration(labelText: l, hintText: 'Otomatik ortalı'),
          onChanged: (_) => setState(() {}),
        ),
      );

  /// Cam sistemlerinde çizilecek kanat/panel sayısı.
  int _panelSayisi(Kalem k) {
    final p = kalemKesim(k)?.sistem ?? '';
    final c = k.camAdedi ?? 0;
    if (c > 0) return c.clamp(1, 40);
    if (p.startsWith("5'li")) return 5;
    if (p.startsWith("3'lü") || urun.id == 'giyotin') return 3;
    return (k.toplamEnMm / 700).ceil().clamp(2, 40);
  }

  bool _panjurVar(Kalem k) => (urun.gruplar.where((g) => g.ad == 'Panjur' || g.ad == 'Kepenk').map((g) => k.secim(g).ad).firstOrNull ?? 'Yok') != 'Yok';

  String? get _hata {
    final h = olcuHatasi(urun.olcuTipi, int.tryParse(_en.text), int.tryParse(_boy.text), int.tryParse(_adet.text));
    if (h != null) return h;
    // L/U balkonda her cephe ayrı kesildiği için hepsinin eni geçerli olmalı.
    for (final (i, en) in _kalem().cepheler.indexed.skip(1)) {
      if (en < 200 || en > 20000) return '${i + 1}. cephe eni 200–20000 mm olmalı';
    }
    return null;
  }

  bool get _ralSecili {
    final g = urun.gruplar.where((g) => g.ad == 'Renk').firstOrNull;
    return g != null && g.secenekler[(_sec['Renk'] ?? 0).clamp(0, g.secenekler.length - 1)].ad.startsWith('RAL');
  }

  Future<void> _ralSec() async {
    final r = await showModalBottomSheet<RalRenk>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kart,
      builder: (c) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(c).size.height * 0.7,
          child: GridView.count(
            padding: const EdgeInsets.all(12),
            crossAxisCount: MediaQuery.of(c).size.width > 700 ? 6 : 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.95,
            children: [
              for (final r in ralKatalogu)
                InkWell(
                  key: Key('ral_${r.kod}'),
                  onTap: () => Navigator.pop(c, r),
                  borderRadius: BorderRadius.circular(10),
                  child: Column(children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Color(r.hex),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: cizgi),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('RAL ${r.kod}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    Text(r.ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: soluk)),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
    if (r != null) setState(() => _ral.text = r.kod);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.u.ayarlar;
    final hata = _hata;
    final k = _kalem();
    final r = hata == null ? kalemHesapla(k, a) : null;
    final renkAdi = urun.gruplar.where((g) => g.ad == 'Renk').map((g) => k.secim(g).ad).firstOrNull;
    final birim = a.fiyat(urun).birim.etiket;
    final dogrusal = urun.olcuTipi == OlcuTipi.dogrusal;

    Widget sayi(String l, TextEditingController c, String key) => Expanded(
          child: TextField(
            key: Key(key),
            controller: c,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l),
            onChanged: (_) => setState(() {}),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(urun.ad)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
        children: [
          RepaintBoundary(
            key: _cizimKey,
            child: SizedBox(
            height: 200,
            child: Card(
              child: _uc3(GestureDetector(
                key: const Key('cizim'),
                onHorizontalDragUpdate: urun.id == 'kis_bahcesi' ? (d) => setState(() => _kisAci = (_kisAci + d.delta.dx * 0.01).clamp(-1.3, 1.3)) : (d) => setState(() => _aci3d = (_aci3d + d.delta.dx * 0.006).clamp(-0.9, 0.9)),
                onTapUp: (d) {
                  final box = context.findRenderObject();
                  final size = Size(MediaQuery.of(context).size.width - 32, 200);
                  final (r, olcek) = _Cizim.yerlesim(size, (k.cepheSayisi > 1 ? k.toplamEnMm : k.enMm).toDouble(), dogrusal ? 1000 : k.boyMm.toDouble(), k.aciliMi ? (k.en2Mm ?? 0).toDouble() : 0, _panjurVar(k));
                  if (box == null || olcek <= 0 || !r.contains(d.localPosition)) return;
                  final i = k.bolmeBul((d.localPosition.dx - r.left) / olcek, (d.localPosition.dy - r.top) / (r.height / k.boyMm));
                  setState(() {
                    if (_kanatlar.isEmpty) _kanatlar.addAll(k.kanatlar);
                    if (_kanatlar.contains(i)) {
                      if (_kanatlar.length > 1) {
                        _kanatlar.remove(i);
                        _kanatTipleri.remove(i);
                      }
                    } else {
                      _kanatlar.add(i);
                    }
                  });
                },
                child: CustomPaint(
                painter: _Cizim(
                  en: (k.cepheSayisi > 1 ? k.toplamEnMm : k.enMm).toDouble(),
                  cepheler: k.cepheler,
                  korkuluk: urun.id == 'kis_bahcesi' ? [k.secimAdi('Şablon', ''), k.secimAdi('Çatı', ''), for (final ad in const ['Ön cephe', 'Sol cephe', 'Sağ cephe', 'Arka cephe']) k.kisAcikCepheler.contains(ad) ? k.secimAdi(ad, 'Açık (boş)') : 'Duvar', '${k.onYuk}', '${k.arkaYuk}', '${k.boyMm}', '${k.camAdedi ?? max(2, (k.enMm / 1000).round())}', '$_kisAci', k.secimAdi('Kapı yeri', 'Yok'), k.secimAdi('Kapı tipi', ''), k.secimAdi('Orta kayıt', 'Yok'), k.dikeyOlculer.join(',')] : urun.id == 'seksiyonel' ? [k.secimAdi('Panel', ''), k.secimAdi('Yaya kapısı', 'Yok'), ''] : urun.id == 'otomatik_gecis' ? [k.secimAdi('Sistem', ''), '', '', ''] : urun.id == 'kepenk' ? [k.secimAdi('Görünüm', 'Kapalı'), k.secimAdi('Lamel / panel', ''), k.secimAdi('Kutu', 'Kutusuz')] : urun.id == 'zip_perde' || urun.id == 'tavan_zip' ? [urun.id == 'tavan_zip' ? 'Yatay' : k.secimAdi('Yön', 'Dikey'), k.secimAdi('Kumaş', ''), k.secimAdi('Hareket', '')] : urun.id == 'ruzgar_kirici' ? [k.secimAdi('Model', 'Standart'), k.secimAdi('Hareket', 'Manuel')] : urun.id == 'kupeste' ? [k.secimAdi('Kullanım', ''), k.secimAdi('Dolgu', ''), k.secimAdi('Alt baza', 'Yok'), k.secimAdi('Üst küpeşte', 'Yok')] : const [],
                  jaluzi: k.secimAdi('Cam', '').startsWith('Jaluzili') ? 1 : 0,
                  altSabit: k.boyMm > 0 ? (k.altSabitMm ?? 400) / k.boyMm : 0,
                  ustSabit: k.boyMm > 0 ? (k.ustSabitMm ?? 400) / k.boyMm : 0,
                  ortaKayit: k.secimAdi('Orta kayıt', 'Yok') == 'Var' && k.boyMm > 0 ? (k.ortaKayitMm ?? 1000) / k.boyMm : 0,
                  boy: dogrusal ? 1000 : k.boyMm.toDouble(),
                  renk: _malzemeRenk ?? (_ralSecili && ralBul(_ral.text) != null ? Color(ralBul(_ral.text)!.hex) : (_renkHex[renkAdi] ?? soluk)),
                  kanat: urun.gruplar.where((g) => g.ad == 'Kanat').map((g) => k.secim(g).ad).firstOrNull ?? '',
                  xler: k.kayitParcalari(true),
                  yler: k.kayitParcalari(false),
                  en2: k.aciliMi ? (k.en2Mm ?? 0).toDouble() : 0,
                  aci: k.aciDerece ?? 90,
                  panjur: urun.gruplar.where((g) => g.ad == 'Panjur' || g.ad == 'Kepenk').map((g) => k.secim(g).ad).firstOrNull ?? 'Yok',
                  dukkanKapi: k.secimAdi('Dükkan kapısı', 'Yok'),
                  sineklik: k.sineklikTipi != 'Yok' || urun.id == 'sineklik',
                  sinekTip: urun.id == 'sineklik' ? k.secimAdi('Tip', 'Plise') : k.sineklikTipi,
                  sistem: urun.id,
                  panel: _panelSayisi(k),
                  tasarim: k.secimAdi('Tasarım', 'Düz'),
                  acilim: k.secimAdi('Açılım', 'Sağa toplanır'),
                  sabitDog: k.secimAdi('Sabit doğrama', 'Yok'),
                  pervaz: urun.gruplar.where((g) => g.ad == 'Pervaz').map((g) => k.secim(g).ad).firstOrNull ?? 'Yok',
                  kirik: k.kirikKose,
                  kirikEnOran: k.enMm > 0 ? k.kirikEn / k.enMm : 0,
                  kirikBoyOran: k.boyMm > 0 ? k.kirikBoy / max(k.boyMm, k.sagBoy) : 0,
                  solOran: k.egimliMi ? k.boyMm / max(k.boyMm, k.sagBoy) : 1,
                  sagOran: k.egimliMi ? k.sagBoy / max(k.boyMm, k.sagBoy) : 1,
                  kanatRect: [for (final i in k.kanatlar) k.bolme(i)],
                  kanatAdlari: [for (final i in k.kanatlar) k.kanatAdi(i)],
                  zip: k.zipTipi != 'Yok',
                  kupeste: urun.gruplar.where((g) => g.ad == 'Önüne küpeşte').map((g) => k.secim(g).ad).firstOrNull ?? 'Yok',
                ),
                child: const SizedBox.expand(),
              ),
              )),
            ),
          )),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: FilledButton.tonalIcon(key: const Key('elle_ciz'), onPressed: urun.olcuTipi == OlcuTipi.dograma ? _elleCiz : _elleCizSistem, icon: const Icon(Icons.draw), label: const Text('Elle çiz')),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Wrap(spacing: 0, runSpacing: 0, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (urun.id != 'kis_bahcesi')
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(label: const Text('3D görünüm', style: TextStyle(fontSize: 11)), selected: _uc3Acik, onSelected: (v) => setState(() => _uc3Acik = v), visualDensity: VisualDensity.compact),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ActionChip(
                  key: const Key('foto_goster'),
                  avatar: const Icon(Icons.photo_camera, size: 16),
                  label: const Text('Fotoğrafta göster', style: TextStyle(fontSize: 11)),
                  visualDensity: VisualDensity.compact,
                  onPressed: _fotodaGoster,
                ),
              ),
              for (final m in _malzemeler.keys)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(label: Text(m, style: const TextStyle(fontSize: 11)), selected: _malzeme == m, onSelected: (_) => setState(() => _malzeme = m), visualDensity: VisualDensity.compact),
                ),
            ]),
          ),
          if (urun.olcuTipi == OlcuTipi.dograma) const Text('Kanadın yerini seçmek için çizimde bölmeye dokun.', style: TextStyle(fontSize: 11, color: soluk)),
          const SizedBox(height: 12),
          Row(children: [
            sayi(urun.id == 'kis_bahcesi' ? 'Genişlik (mm)' : k.cepheSayisi > 1 ? '1. cephe eni (mm)' : 'En (mm)', _en, 'en'),
            const SizedBox(width: 8),
            if (!dogrusal) ...[sayi(urun.id == 'kis_bahcesi' ? 'Derinlik / çıkma (mm)' : 'Boy (mm)', _boy, 'boy'), const SizedBox(width: 8)],
            sayi('Adet', _adet, 'adet'),
          ]),
          if (hata != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(hata, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 8),
          for (final g in urun.gruplar.where((g) => _simgeli.containsKey(g.ad))) ...[
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (var i = 0; i < g.secenekler.length; i++)
                Tooltip(
                  message: g.secenekler[i].ad,
                  child: ChoiceChip(
                    key: Key('simge_${g.ad}_$i'),
                    avatar: g.ad == 'Kanat'
                        ? SizedBox(width: 22, height: 22, child: CustomPaint(painter: _KanatIkon(g.secenekler[i].ad)))
                        : Text(_simgeli[g.ad]![i % _simgeli[g.ad]!.length], style: const TextStyle(fontSize: 18)),
                    label: Text(g.secenekler[i].ad, style: const TextStyle(fontSize: 12)),
                    selected: (_sec[g.ad] ?? 0) == i,
                    onSelected: (_) => setState(() {
                      _sec[g.ad] = i;
                      // Buradan seçilen tip bütün kanatlara uygulanır.
                      if (g.ad == 'Kanat') _kanatTipleri = {};
                    }),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
          ],
          if (urun.olcuTipi == OlcuTipi.dograma) ...[
            Row(children: [
              Expanded(child: _Sayac(ad: 'Dikey kayıt', anahtar: 'dikey', deger: _dikey, degisti: (v) => _kayitSayisi(() => _dikey = v))),
              const SizedBox(width: 8),
              Expanded(child: _Sayac(ad: 'Yatay kayıt', anahtar: 'yatay', deger: _yatay, degisti: (v) => _kayitSayisi(() => _yatay = v))),
            ]),
            if (_dikey > 0 || _yatay > 0) ...[
              const SizedBox(height: 8),
              Row(children: [
                if (_dikey > 0) _metin('Dikey kayıtlar soldan (mm, virgülle)', _kx, 'kayit_x'),
                if (_dikey > 0 && _yatay > 0) const SizedBox(width: 8),
                if (_yatay > 0) _metin('Yatay kayıtlar üstten (mm, virgülle)', _ky, 'kayit_y'),
              ]),
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Boş bırakılan kayıtlar standart olarak eşit aralıklı ortalanır.', style: TextStyle(fontSize: 11, color: soluk)),
              ),
            ],
            if (k.egimliMi) ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text('Sol yükseklik = Boy (${k.boyMm} mm)', style: const TextStyle(fontSize: 12, color: soluk))),
                sayi('Sağ yükseklik (mm)', _sagBoy, 'sag_boy'),
              ]),
            ],
            if (k.kirikKose != 0) ...[
              const SizedBox(height: 8),
              Row(children: [
                sayi('Kırık yatay (mm)', _kirikEn, 'kirik_en'),
                const SizedBox(width: 8),
                sayi('Kırık dikey (mm)', _kirikBoy, 'kirik_boy'),
              ]),
            ],
            if (k.aciliMi) ...[
              const SizedBox(height: 8),
              Row(children: [
                sayi('Köşe açısı (°)', _aci, 'aci'),
                const SizedBox(width: 8),
                sayi('2. kol eni (mm)', _en2, 'en2'),
              ]),
            ],
            const SizedBox(height: 8),
          ],
          if (urun.id == 'kis_bahcesi') ...[
            const SizedBox(height: 8),
            Row(children: [
              sayi('Ön yükseklik (mm)', _onYuk, 'on_yuk'),
              const SizedBox(width: 8),
              sayi('Arka / duvar yük. (mm)', _duvar, 'arka_duvar'),
              const SizedBox(width: 8),
              sayi('Çatı bölme adedi', _camAdedi, 'cati_bolme'),
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                k.boyMm > 0 ? 'Çatı eğimi: ${(atan2((k.arkaYuk - k.onYuk).toDouble(), k.boyMm.toDouble()) * 180 / pi).toStringAsFixed(1)}° (%${((k.arkaYuk - k.onYuk) / k.boyMm * 100).toStringAsFixed(1)})' : '',
                style: const TextStyle(fontSize: 12, color: soluk),
              ),
            ),
            Row(children: [_metin('Ön cephe ara kutu profil yerleri (soldan mm, ör. 2250, 4500)', _kx, 'kutu_ara')]),
          ],
          if (urun.olcuTipi == OlcuTipi.camSistem) ...[
            const SizedBox(height: 8),
            Row(children: [
              if (k.cepheSayisi > 1) sayi('2. cephe eni (mm)', _en2, 'cephe2'),
              if (k.cepheSayisi > 2) ...[const SizedBox(width: 8), sayi('3. cephe eni (mm)', _en3, 'cephe3')],
              if (k.cepheSayisi > 1) const SizedBox(width: 8),
              sayi('Cam adedi (boş: otomatik)', _camAdedi, 'cam_adedi'),
            ]),
            if (k.secimAdi('Sabit doğrama', 'Yok') != 'Yok' || k.secimAdi('Orta kayıt', 'Yok') == 'Var') ...[
              const SizedBox(height: 8),
              Row(children: [
                if (k.secimAdi('Sabit doğrama', 'Yok').contains('Altta')) ...[sayi('Alt sabit yük. (mm)', _altSabit, 'alt_sabit'), const SizedBox(width: 8)],
                if (k.secimAdi('Sabit doğrama', 'Yok').toLowerCase().contains('üstte')) ...[sayi('Üst sabit yük. (mm)', _ustSabit, 'ust_sabit'), const SizedBox(width: 8)],
                if (k.secimAdi('Orta kayıt', 'Yok') == 'Var') sayi('Orta kayıt (alttan mm)', _orta, 'orta_kayit'),
              ]),
            ],
          ],
          const SizedBox(height: 10),
          TextField(controller: _etiket, decoration: const InputDecoration(labelText: 'Etiket (ör. Salon)')),
          const SizedBox(height: 12),
          if (urun.gruplar.any((g) => _sekmeli.contains(g.ad)))
            _Sekmeler(
              gruplar: [for (final g in urun.gruplar) if (_sekmeli.contains(g.ad)) g],
              sec: _sec,
              degisti: () => setState(() {}),
            ),
          for (final g in urun.gruplar.where((g) => g.ad != 'Marka' && !_simgeli.containsKey(g.ad) && !_sekmeli.contains(g.ad) && (!g.ad.endsWith(' cephe') || urun.id != 'kis_bahcesi' || k.kisAcikCepheler.contains(g.ad)))) ...[
            if (g.ad == 'Seri')
              SeriKutusu(ad: _seri?.ad ?? k.secim(g).ad, dokun: () => _seriSec(g))
            else ...[
            Text(g.ad, style: const TextStyle(color: soluk, fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (var i = 0; i < g.secenekler.length; i++)
                ChoiceChip(
                  label: Text(g.secenekler[i].ad),
                  selected: (_sec[g.ad] ?? 0) == i,
                  onSelected: (_) => setState(() => _sec[g.ad] = i),
                ),
            ]),
            ],
            const SizedBox(height: 12),
          ],
          if (_kalem().knnMi) ...[
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('arka_ucgen'),
                  controller: _ucgen,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Arka üçgen (mm)', hintText: 'Otomatik'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ]),
            const SizedBox(height: 12),
          ],
          if (_kalem().ozelFiyatli) ...[
            TextField(
              key: const Key('ozel_fiyat'),
              controller: _ozel,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Özel malzeme fiyatı (adet başı)',
                suffixText: widget.u.ayarlar.paraBirimi.sembol,
                helperText: 'Müşteri isteğine göre fiyatlandırılır',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
          ],
          if (_ralSecili) ...[
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('ral'),
                  controller: _ral,
                  decoration: InputDecoration(
                    labelText: 'RAL kodu (ör. 7016)',
                    helperText: ralBul(_ral.text)?.ad,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: const Key('ral_katalog'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                onPressed: _ralSec,
                icon: const Icon(Icons.palette_outlined),
                label: const Text('Katalog'),
              ),
            ]),
            const SizedBox(height: 12),
          ],
          if (r != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  for (final s in r.satirlar)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        Expanded(child: Text(s.detay.isEmpty ? s.ad : '${s.ad} (${s.detay})', style: const TextStyle(color: Color(0xFF334155)))),
                        Text(paraYaz(s.kurus, a.paraBirimi)),
                      ]),
                    ),
                  const Divider(),
                  if (urun.id == 'seksiyonel')
                    Text('Panel sayısı: ${k.panelSayisi} (610 mm panel)', style: const TextStyle(fontSize: 12, color: soluk)),
                  Text('Fiyat neden bu? ${r.aciklama} Birim: $birim.', style: const TextStyle(fontSize: 12, color: soluk)),
                ]),
              ),
            ),
            for (final (i, ks) in kalemKesimler(k).indexed)
              Card(
                child: ExpansionTile(
                  key: Key(i == 0 ? 'kesim_listesi' : 'kesim_listesi_${i + 1}'),
                  title: Text('Kesim listesi · ${k.cepheSayisi > 1 ? '${i + 1}. cephe (${k.cepheler[i]} mm) · ' : ''}${ks.sistem}'),
                  subtitle: Text('${ks.toplamKg.toStringAsFixed(2)} kg profil · ${ks.cam.m2.toStringAsFixed(2)} m² cam', style: const TextStyle(fontSize: 12, color: soluk)),
                  children: [
                    for (final p in ks.profiller)
                      ListTile(
                        dense: true,
                        title: Text('${p.kod} ${p.ad}'),
                        trailing: Text('${p.olcu.toStringAsFixed(1)} mm × ${p.adet}'),
                      ),
                    ListTile(
                      dense: true,
                      title: Text('Cam: ${ks.cam.ad}'),
                      trailing: Text('${ks.cam.en.toStringAsFixed(1)} × ${ks.cam.boy.toStringAsFixed(1)} × ${ks.cam.adet}'),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Tahmini (KDV hariç)', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: soluk)),
                // Dar telefonda uzun tutar iki satıra bölünmez, küçülür.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(r == null ? '—' : paraYaz(r.netKurus, a.paraBirimi),
                      key: const Key('anlik_fiyat'),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: mavi)),
                ),
              ]),
            ),
            if (widget.mevcut == null) ...[
              Flexible(
                child: OutlinedButton.icon(
                  key: const Key('poz_ekle'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52), padding: const EdgeInsets.symmetric(horizontal: 12)),
                  icon: const Icon(Icons.add),
                  label: Text(urun.olcuTipi == OlcuTipi.camSistem ? 'Balkon ekle' : 'Poz ekle', maxLines: 1, overflow: TextOverflow.ellipsis),
                  onPressed: hata != null
                      ? null
                      : () {
                          final yeni = _kalem();
                          _cizimSakla(yeni.id);
                          widget.u.kalemKaydet(yeni);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${_etiket.text} eklendi. Yeni poz ölçüsünü gir.')));
                          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => KalemEkrani(u: widget.u, urun: urun)));
                        },
                ),
              ),
              const SizedBox(width: 8),
            ],
            FilledButton(
              key: const Key('kalem_ekle'),
              style: FilledButton.styleFrom(minimumSize: const Size(96, 52), padding: const EdgeInsets.symmetric(horizontal: 14)),
              onPressed: hata != null
                  ? null
                  : () {
                      final yeni = _kalem();
                      _cizimSakla(yeni.id);
                      widget.u.kalemKaydet(yeni);
                      Navigator.popUntil(context, (r) => r.isFirst);
                    },
              child: Text(widget.mevcut == null ? 'Teklife ekle' : 'Kaydet'),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Basit teknik çizim: kasa, orta kayıtlar ve ölçü çizgileri.
class _Cizim extends CustomPainter {
  _Cizim({required this.en, required this.boy, required this.renk, this.kanat = '', this.xler = const [], this.yler = const [], this.en2 = 0, this.aci = 90, this.panjur = 'Yok', this.kupeste = 'Yok', this.sineklik = false, this.zip = false, this.kanatRect = const [], this.kanatAdlari = const [], this.solOran = 1, this.sagOran = 1, this.kirik = 0, this.kirikEnOran = 0, this.kirikBoyOran = 0, this.pervaz = 'Yok', this.sistem = '', this.panel = 0, this.tasarim = 'Düz', this.acilim = 'Sağa toplanır', this.sabitDog = 'Yok', this.cepheler = const [], this.altSabit = 0.2, this.ustSabit = 0.2, this.ortaKayit = 0, this.jaluzi = 0, this.korkuluk = const [], this.sinekTip = '', this.dukkanKapi = 'Yok'});
  final String dukkanKapi;
  final String sinekTip;
  final List<String> korkuluk;
  final int jaluzi;
  final List<int> cepheler;
  final double altSabit, ustSabit, ortaKayit;
  final String tasarim, acilim, sabitDog;
  final String sistem;
  final int panel;
  final String pervaz;
  final int kirik;
  final double kirikEnOran, kirikBoyOran;
  final double solOran, sagOran;
  final List<(double, double, double, double)> kanatRect;
  final List<String> kanatAdlari;

  static (Rect, double) yerlesim(Size s, double en, double boy, double en2, bool panjur) {
    final olcek = ((s.width - 60) / (en + en2)).clamp(0.0, (s.height - 40) / boy);
    final w = en * olcek, h = boy * olcek, w2 = en2 * olcek;
    final kutu = panjur ? 18.0 : 0.0;
    return (Rect.fromLTWH((s.width - w - w2) / 2, (s.height - h) / 2 - 6 + kutu / 2, w, h - kutu), olcek);
  }
  final bool sineklik, zip;
  final String panjur, kupeste;
  final double en, boy, en2;
  final Color renk;
  final String kanat;
  /// Kayıt parçaları (mm): (konum, başlangıç, bitiş).
  final List<(double, double, double)> xler, yler;
  final int aci;

  @override
  void paint(Canvas c, Size s) {
    if (en <= 0 || boy <= 0) return;
    final olcek = ((s.width - 60) / (en + en2)).clamp(0.0, (s.height - 40) / boy);
    final w = en * olcek, h = boy * olcek, w2 = en2 * olcek;
    final kutu = panjur == 'Yok' ? 0.0 : 18.0;
    final r = Rect.fromLTWH((s.width - w - w2) / 2, (s.height - h) / 2 - 6 + kutu / 2, w, h - kutu);
    if (zip) {
      // Zip perde: doğrama ölçüsünde, arkada kumaş görünümü + üst kutu.
      final zr = r.inflate(5);
      c.drawRect(zr, Paint()..color = const Color(0xFF475569));
      final kumas = Paint()
        ..color = const Color(0x33000000)
        ..strokeWidth = 1;
      for (var yy = zr.top; yy < zr.bottom; yy += 4) {
        c.drawLine(Offset(zr.left, yy), Offset(zr.right, yy), kumas);
      }
      c.drawRect(Rect.fromLTWH(zr.left - 3, zr.top - 8, zr.width + 6, 8), Paint()..color = const Color(0xFF94A3B8));
    }
    // Eğimli doğrama: üst kenar sol/sağ yüksekliğe göre eğik.
    final kx = r.width * kirikEnOran, ky = r.height * kirikBoyOran;
    final solUst = Offset(r.left, r.bottom - r.height * solOran);
    final sagUst = Offset(r.right, r.bottom - r.height * sagOran);
    final govde = Path()..moveTo(r.left, r.bottom);
    if (kirik == 1 || kirik == 3) {
      govde
        ..lineTo(solUst.dx, solUst.dy + ky)
        ..lineTo(solUst.dx + kx, solUst.dy);
    } else {
      govde.lineTo(solUst.dx, solUst.dy);
    }
    if (kirik == 2 || kirik == 3) {
      govde
        ..lineTo(sagUst.dx - kx, sagUst.dy)
        ..lineTo(sagUst.dx, sagUst.dy + ky);
    } else {
      govde.lineTo(sagUst.dx, sagUst.dy);
    }
    govde
      ..lineTo(r.right, r.bottom)
      ..close();
    final hat = Paint()
      ..color = const Color(0xFF64748B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    if (pervaz != 'Yok') {
      // Pervaz: kasaya bitişik bant; 3 tarafta alt yok, tek sağ/sol sadece o yan.
      const g = 9.0;
      final pv = Paint()..color = Color.lerp(renk, const Color(0xFF64748B), 0.35)!;
      final ust = pervaz.startsWith('3') || pervaz.startsWith('4');
      final alt = pervaz.startsWith('4');
      final sol = pervaz != 'Tek sağ', sag = pervaz != 'Tek sol';
      final ty = ust ? r.top - g : r.top, by = alt ? r.bottom + g : r.bottom;
      final bantlar = [
        if (ust) Rect.fromLTRB(r.left - (sol ? g : 0), r.top - g, r.right + (sag ? g : 0), r.top),
        if (alt) Rect.fromLTRB(r.left - (sol ? g : 0), r.bottom, r.right + (sag ? g : 0), r.bottom + g),
        if (sol) Rect.fromLTRB(r.left - g, ty, r.left, by),
        if (sag) Rect.fromLTRB(r.right, ty, r.right + g, by),
      ];
      for (final b in bantlar) {
        c.drawRect(b, pv);
      }
      for (final b in bantlar) {
        c.drawRect(b, hat);
      }
    }
    final korkulukMu = sistem == 'kupeste' || sistem == 'ruzgar_kirici' || sistem == 'zip_perde' || sistem == 'tavan_zip' || sistem == 'kepenk' || sistem == 'seksiyonel' || sistem == 'otomatik_gecis' || sistem == 'kis_bahcesi';
    if (!korkulukMu) c.drawPath(govde, Paint()..color = zip ? const Color(0xCCDBEAFE) : const Color(0xFFDBEAFE));
    final p = Paint()
      ..color = renk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    // Kasa: içe doğru kalın profil bandı ve ince hatlar (sabit bölmelerde de görünür).
    c.save();
    if (korkulukMu) {
      c.clipRect(sistem == 'kis_bahcesi' ? Offset.zero & s : r.inflate(24));
    } else {
      c.drawPath(govde, hat);
      c.clipPath(govde);
      c.drawPath(govde, Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12);
      c.drawPath(govde, Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10);
    }
    if (w2 > 0) {
      // Açılı ikinci kol: perspektif paralelkenar.
      final egim = h * 0.12;
      final kol = Path()
        ..moveTo(r.right, r.top)
        ..lineTo(r.right + w2, r.top + egim)
        ..lineTo(r.right + w2, r.bottom - egim)
        ..lineTo(r.right, r.bottom)
        ..close();
      c.drawPath(kol, Paint()..color = const Color(0xFFDBEAFE));
      c.drawPath(kol, Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5);
      final at = TextPainter(text: TextSpan(text: '$aci°', style: const TextStyle(color: soluk, fontSize: 11)), textDirection: TextDirection.ltr)..layout();
      at.paint(c, Offset(r.right - at.width / 2, r.top - 14));
    }
    final dy = r.height / boy;
    for (final (x, a, b) in xler) {
      final xx = r.left + x.clamp(0, en) * olcek;
      c.drawLine(Offset(xx, r.top + a * dy), Offset(xx, r.top + b * dy), p..strokeWidth = 4);
    }
    for (final (y, a, b) in yler) {
      final yy = r.top + y.clamp(0, boy) * dy;
      c.drawLine(Offset(r.left + a * olcek, yy), Offset(r.left + b * olcek, yy), p..strokeWidth = 4);
    }
    if (kutu > 0) {
      // Panjur / monoblok kutusu ve lamel çizgileri.
      final kr = Rect.fromLTWH(r.left, r.top - kutu, r.width, kutu);
      c.drawRect(kr, Paint()..color = panjur == 'Monoblok' ? renk : const Color(0xFF64748B));
      final lamel = Paint()
        ..color = const Color(0x5594A3B8)
        ..strokeWidth = 1;
      for (var yy = r.top + 6; yy < r.top + r.height * 0.35; yy += 6) {
        c.drawLine(Offset(r.left + 3, yy), Offset(r.right - 3, yy), lamel);
      }
    }
    if (kupeste != 'Yok') {
      // Önüne küpeşte: alt üçte birde korkuluk.
      final kp = Paint()
        ..color = const Color(0xFFCBD5E1)
        ..strokeWidth = 2;
      final ust = r.bottom - r.height * 0.33;
      c.drawLine(Offset(r.left - 4, ust), Offset(r.right + 4, ust), kp..strokeWidth = 3);
      if (kupeste.contains('am')) {
        c.drawRect(Rect.fromLTRB(r.left, ust, r.right, r.bottom), Paint()..color = const Color(0x3360A5FA));
      } else {
        for (var xx = r.left + 8; xx < r.right; xx += 10) {
          c.drawLine(Offset(xx, ust), Offset(xx, r.bottom), kp..strokeWidth = 1.5);
        }
      }
    }
    if (dukkanKapi != 'Yok') {
      // Dükkan kapısı: altta ortada, en fazla 2200 mm boy; tipine göre sembol.
      final cift = dukkanKapi.contains('çift') || dukkanKapi.startsWith('Fotoselli');
      final kw = min(r.width * 0.45, (cift ? 1800 : 1000) * olcek), kh = min(r.height - 6, 2200 * olcek);
      final kr = Rect.fromLTWH(r.center.dx - kw / 2, r.bottom - kh, kw, kh);
      c.drawRect(kr, Paint()..color = const Color(0xFFE0F2FE));
      final kp = Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 4;
      c.drawRect(kr, kp);
      final ok = Paint()..color = const Color(0xFF0369A1)..style = PaintingStyle.stroke..strokeWidth = 1.5;
      if (dukkanKapi.startsWith('Fotoselli')) {
        c.drawLine(Offset(kr.center.dx, kr.top), Offset(kr.center.dx, kr.bottom), kp..strokeWidth = 2);
        for (final d in [-1.0, 1.0]) {
          final a = Offset(kr.center.dx + d * 6, kr.center.dy), b = Offset(kr.center.dx + d * kw * 0.35, kr.center.dy);
          c.drawLine(a, b, ok);
          c.drawLine(b, b + Offset(-d * 6, -4), ok);
          c.drawLine(b, b + Offset(-d * 6, 4), ok);
        }
        c.drawCircle(Offset(kr.center.dx, kr.top - 5), 3, Paint()..color = const Color(0xFFDC2626));
      } else {
        final kanatlar2 = cift ? [Rect.fromLTRB(kr.left, kr.top, kr.center.dx, kr.bottom), Rect.fromLTRB(kr.center.dx, kr.top, kr.right, kr.bottom)] : [kr];
        for (var i = 0; i < kanatlar2.length; i++) {
          final b = kanatlar2[i].deflate(4);
          c.drawRect(b, kp..strokeWidth = 2);
          final menteseSol = i == 0;
          final m = menteseSol ? b.left : b.right, u = menteseSol ? b.right : b.left;
          c.drawLine(Offset(u, b.top), Offset(m, b.center.dy), ok);
          c.drawLine(Offset(u, b.bottom), Offset(m, b.center.dy), ok);
          c.drawLine(Offset(u + (menteseSol ? -6 : 6), b.center.dy - 8), Offset(u + (menteseSol ? -6 : 6), b.center.dy + 8), Paint()..color = const Color(0xFF334155)..strokeWidth = 3);
        }
        if (dukkanKapi.startsWith('Otomatik')) {
          c.drawCircle(Offset(kr.center.dx, kr.top - 5), 3, Paint()..color = const Color(0xFFDC2626));
        }
      }
    }
    if (sineklik) {
      // Sineklik: kanat bölmesinde (ürünün kendisinde tüm alanda) tipe göre çizim.
      final kb = sistem == 'sineklik' ? r.deflate(8) : _mmRect(kanatRect.isEmpty ? (0, 0, en, boy) : kanatRect.first, r, olcek).deflate(5);
      final tel = Paint()
        ..color = const Color(0x5594A3B8)
        ..strokeWidth = 0.8;
      final cer = Paint()
        ..color = const Color(0xFF475569)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      final ok = Paint()
        ..color = const Color(0xFF0369A1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      void ag(Rect a) {
        for (var xx = a.left; xx < a.right; xx += 5) {
          c.drawLine(Offset(xx, a.top), Offset(xx, a.bottom), tel);
        }
        for (var yy = a.top; yy < a.bottom; yy += 5) {
          c.drawLine(Offset(a.left, yy), Offset(a.right, yy), tel);
        }
      }
      void okCiz(Offset a, Offset b) {
        c.drawLine(a, b, ok);
        final d = (b - a) / (b - a).distance * 7;
        final n = Offset(-d.dy, d.dx) * 0.6;
        c.drawLine(b, b - d + n, ok);
        c.drawLine(b, b - d - n, ok);
      }
      if (sinekTip.startsWith('Plise')) {
        // Plise: dikey katlı tül, yana açılır.
        final w = kb.width * 0.55;
        final pl = Rect.fromLTWH(kb.left, kb.top, w, kb.height);
        final z = Path()..moveTo(pl.left, pl.top);
        var sol = true;
        for (var xx = pl.left; xx <= pl.right; xx += 6) {
          z.lineTo(xx, sol ? pl.top : pl.top + 4);
          sol = !sol;
        }
        for (var xx = pl.left; xx < pl.right; xx += 6) {
          c.drawLine(Offset(xx, pl.top), Offset(xx, pl.bottom), Paint()..color = const Color(0x8894A3B8)..strokeWidth = 1.2);
        }
        c.drawRect(pl, cer);
        c.drawLine(Offset(pl.right, kb.top), Offset(pl.right, kb.bottom), cer..strokeWidth = 4);
        cer.strokeWidth = 2;
        okCiz(Offset(pl.right + 6, kb.center.dy), Offset(kb.right - 6, kb.center.dy));
      } else if (sinekTip.startsWith('Menteşe')) {
        // Menteşeli: çerçeveli ağ kanat, menteşe solda.
        ag(kb);
        c.drawRect(kb, cer..strokeWidth = 4);
        cer.strokeWidth = 2;
        for (final f in [0.2, 0.8]) {
          c.drawRect(Rect.fromCenter(center: Offset(kb.left, kb.top + kb.height * f), width: 6, height: 12), Paint()..color = const Color(0xFF334155));
        }
        c.drawLine(Offset(kb.right, kb.top), Offset(kb.left, kb.center.dy), ok);
        c.drawLine(Offset(kb.right, kb.bottom), Offset(kb.left, kb.center.dy), ok);
      } else if (sinekTip.startsWith('Sürme') || sinekTip.startsWith('Sürgü')) {
        // Sürme: üst üste binen iki ağ panel, sağa-sola ok.
        final a1 = Rect.fromLTRB(kb.left, kb.top, kb.center.dx + 6, kb.bottom);
        final a2 = Rect.fromLTRB(kb.center.dx - 6, kb.top + 3, kb.right, kb.bottom - 3);
        ag(a1);
        ag(a2);
        c.drawRect(a1, cer);
        c.drawRect(a2, cer);
        okCiz(Offset(a1.center.dx - 12, a1.center.dy), Offset(a1.center.dx + 12, a1.center.dy));
        okCiz(Offset(a2.center.dx + 12, a2.center.dy), Offset(a2.center.dx - 12, a2.center.dy));
      } else if (sinekTip.startsWith('Stor')) {
        // Stor: üstte kaset, aşağı inen ağ.
        final kaset = Rect.fromLTWH(kb.left - 2, kb.top, kb.width + 4, 10);
        final tul = Rect.fromLTRB(kb.left + 2, kaset.bottom, kb.right - 2, kb.top + kb.height * 0.75);
        ag(tul);
        c.drawRect(kaset, Paint()..color = const Color(0xFF475569));
        c.drawLine(tul.bottomLeft, tul.bottomRight, cer..strokeWidth = 4);
        cer.strokeWidth = 2;
        c.drawLine(Offset(kb.left + 2, kaset.bottom), Offset(kb.left + 2, kb.bottom), cer);
        c.drawLine(Offset(kb.right - 2, kaset.bottom), Offset(kb.right - 2, kb.bottom), cer);
        okCiz(Offset(kb.center.dx, tul.bottom - 24), Offset(kb.center.dx, tul.bottom + 14));
      } else {
        ag(kb);
      }
    }
    // Kanat sembolü (ilk bölmeye): açılır üçgen, sürme ok, sabit boş.
    final kanatlar = kanatRect.isEmpty ? [_mmRect((0, 0, en, boy), r, olcek)] : [for (final k in kanatRect) _mmRect(k, r, olcek)];
    final ince = Paint()
      ..color = soluk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    if (sistem == 'kupeste' && korkuluk.length == 4) {
      // Korkuluk: merdivende eğimli, alt baza ve üst küpeşte görünür.
      final merdiven = korkuluk[0].startsWith('Merdiven');
      final yuk = r.height * (merdiven ? 0.42 : 0);
      double taban(double x) => r.bottom - 4 - (x - r.left) / r.width * yuk;
      final ustY = r.height * (merdiven ? 0.5 : 0.85);
      if (merdiven) {
        // Basamaklar.
        final bas = Path()..moveTo(r.left, r.bottom);
        const n = 6;
        for (var i = 0; i < n; i++) {
          final x0 = r.left + r.width * i / n, x1 = r.left + r.width * (i + 1) / n;
          final y = r.bottom - yuk * (i + 1) / n;
          bas..lineTo(x0, y)..lineTo(x1, y);
        }
        bas..lineTo(r.right, r.bottom)..close();
        c.drawPath(bas, Paint()..color = const Color(0xFFE2E8F0));
        c.drawPath(bas, ince);
      } else {
        c.drawLine(Offset(r.left - 6, r.bottom), Offset(r.right + 6, r.bottom), ince..strokeWidth = 2);
      }
      final baza = !korkuluk[2].startsWith('Yok');
      final bazaH = baza ? (korkuluk[2].startsWith('Mini') ? 0.0 : 10.0) : 0.0;
      Offset alt(double x) => Offset(x, taban(x) - bazaH);
      Offset ust(double x) => Offset(x, taban(x) - ustY);
      // Dolgu.
      final dolgu = korkuluk[1];
      final govdeK = Path()..moveTo(alt(r.left).dx, alt(r.left).dy)..lineTo(alt(r.right).dx, alt(r.right).dy)..lineTo(ust(r.right).dx, ust(r.right).dy + 4)..lineTo(ust(r.left).dx, ust(r.left).dy + 4)..close();
      final panelSay = max(1, (en / 1000).round());
      if (dolgu.startsWith('Cam')) {
        c.drawPath(govdeK, Paint()..color = const Color(0x5538BDF8));
        for (var i = 1; i < panelSay; i++) {
          final x = r.left + r.width * i / panelSay;
          c.drawLine(alt(x), ust(x) + const Offset(0, 4), Paint()..color = Colors.white..strokeWidth = 3);
        }
      } else if (dolgu.startsWith('Çubuk')) {
        for (var x = r.left + 8; x < r.right; x += 10) {
          c.drawLine(alt(x), ust(x), Paint()..color = renk..strokeWidth = 2);
        }
      } else {
        c.drawPath(govdeK, Paint()..color = renk.withValues(alpha: 0.5));
      }
      c.drawPath(govdeK, ince);
      // Dikmeler (baza yoksa) ya da mini kıskaçlar.
      if (!baza || korkuluk[2].startsWith('Mini')) {
        for (var i = 0; i <= panelSay; i++) {
          final x = (r.left + r.width * i / panelSay).clamp(r.left + 3, r.right - 3);
          if (!baza) {
            c.drawLine(Offset(x, taban(x)), ust(x), Paint()..color = renk..strokeWidth = 5);
          } else {
            for (final f in [0.25, 0.75]) {
              final xx = r.left + r.width * (i + f) / panelSay;
              if (xx < r.right) c.drawRect(Rect.fromCenter(center: Offset(xx, taban(xx) - 6), width: 8, height: 12), Paint()..color = const Color(0xFF334155));
            }
          }
        }
      }
      // Alt baza profili.
      if (bazaH > 0) {
        final bp = Path()..moveTo(r.left, taban(r.left))..lineTo(r.right, taban(r.right))..lineTo(r.right, taban(r.right) - bazaH)..lineTo(r.left, taban(r.left) - bazaH)..close();
        c.drawPath(bp, Paint()..color = const Color(0xFF475569));
        if (korkuluk[2].startsWith('Yandan')) {
          c.drawLine(Offset(r.left, taban(r.left) + 6), Offset(r.right, taban(r.right) + 6), Paint()..color = const Color(0xFF475569)..strokeWidth = 4);
        }
      }
      // Üst küpeşte profili.
      final kp = korkuluk[3];
      if (!kp.startsWith('Yok')) {
        final kalin = kp.startsWith('U') ? 5.0 : 8.0;
        final renkK = kp.startsWith('Ahşap') ? const Color(0xFF92400E) : renk;
        c.drawLine(ust(r.left - 6), ust(r.right + 6), Paint()..color = const Color(0xFF334155)..strokeWidth = kalin + 2..strokeCap = kp.startsWith('Yuvarlak') ? StrokeCap.round : StrokeCap.butt);
        c.drawLine(ust(r.left - 6), ust(r.right + 6), Paint()..color = renkK..strokeWidth = kalin..strokeCap = kp.startsWith('Yuvarlak') ? StrokeCap.round : StrokeCap.butt);
      }
    } else if (sistem == 'kis_bahcesi' && korkuluk.length == 15) {
      _kisBahcesiCiz(c, s, korkuluk);
    } else if (sistem == 'seksiyonel' && korkuluk.length == 3) {
      // Seksiyonel kapı: yatay paneller, panel tipine göre desen, yaya kapısı.
      final pn = korkuluk[0];
      final n = max(3, (boy / 550).round());
      final kenar = Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5;
      final kasa = Rect.fromLTRB(r.left, r.top, r.right, r.bottom);
      c.drawRect(kasa, Paint()..color = renk);
      final ph = kasa.height / n;
      for (var i = 0; i < n; i++) {
        final pr = Rect.fromLTWH(kasa.left + 4, kasa.top + ph * i + 1, kasa.width - 8, ph - 2);
        c.drawRect(pr, kenar);
        if (pn.contains('çizgili')) {
          for (var k2 = 1; k2 < 4; k2++) {
            final y = pr.top + pr.height * k2 / 4;
            c.drawLine(Offset(pr.left + 3, y), Offset(pr.right - 3, y), Paint()..color = const Color(0x33000000)..strokeWidth = 1);
          }
        } else if (pn.contains('kaset')) {
          final kw = pr.width / 5;
          for (var k2 = 0; k2 < 5; k2++) {
            c.drawRect(Rect.fromLTWH(pr.left + kw * k2 + 4, pr.top + 4, kw - 8, pr.height - 8), Paint()..color = const Color(0x33000000)..style = PaintingStyle.stroke..strokeWidth = 1.2);
          }
        } else if (pn.contains('Camlı')) {
          final kw = pr.width / 4;
          for (var k2 = 0; k2 < 4; k2++) {
            final g = Rect.fromLTWH(pr.left + kw * k2 + 3, pr.top + 3, kw - 6, pr.height - 6);
            c.drawRect(g, Paint()..color = const Color(0x8838BDF8));
            c.drawRect(g, kenar);
          }
        }
      }
      if (korkuluk[1] == 'Var') {
        final yk = Rect.fromLTWH(kasa.left + kasa.width * 0.38, kasa.top + kasa.height * 0.2, kasa.width * 0.24, kasa.height * 0.8);
        c.drawRect(yk, Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 3);
        c.drawCircle(Offset(yk.right - 7, yk.center.dy), 2.5, Paint()..color = const Color(0xFF334155));
      }
      c.drawRect(kasa, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 4);
    } else if (sistem == 'otomatik_gecis' && korkuluk.length == 4) {
      // Otomatik geçiş: sisteme göre bariyer, bollard, kayar cam, bahçe kapısı ya da kepenk.
      final st = korkuluk[0];
      final koyu = Paint()..color = const Color(0xFF334155);
      final zemin = r.bottom;
      c.drawLine(Offset(r.left - 6, zemin), Offset(r.right + 6, zemin), ince..strokeWidth = 2);
      void okCiz(Offset a, Offset b) {
        c.drawLine(a, b, ince);
        final d = (b - a) / (b - a).distance * 7;
        final nn = Offset(-d.dy, d.dx) * 0.6;
        c.drawLine(b, b - d + nn, ince);
        c.drawLine(b, b - d - nn, ince);
      }
      if (st.startsWith('Bariyer') || st.startsWith('Otopark giriş')) {
        final govde = Rect.fromLTWH(r.left, zemin - r.height * 0.55, 26, r.height * 0.55);
        c.drawRRect(RRect.fromRectAndRadius(govde, const Radius.circular(4)), Paint()..color = const Color(0xFFF59E0B));
        c.drawRRect(RRect.fromRectAndRadius(govde, const Radius.circular(4)), Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5);
        final y = govde.top + 10;
        final kol = Rect.fromLTRB(govde.right, y - 4, r.right, y + 4);
        c.drawRect(kol, Paint()..color = Colors.white);
        for (var x = kol.left; x < kol.right; x += 24) {
          c.drawRect(Rect.fromLTRB(x, kol.top, min(x + 12, kol.right), kol.bottom), Paint()..color = const Color(0xFFDC2626));
        }
        c.drawRect(kol, Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1);
        okCiz(Offset(govde.right + 40, y + 30), Offset(govde.right + 40, y - 30));
        if (st.startsWith('Otopark')) {
          final ok2 = Rect.fromLTWH(r.left - 4, zemin - r.height * 0.95, 30, r.height * 0.3);
          c.drawRect(ok2, Paint()..color = const Color(0xFF1E293B));
          final tp = TextPainter(text: const TextSpan(text: 'P', style: TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w800)), textDirection: TextDirection.ltr)..layout();
          tp.paint(c, ok2.center - Offset(tp.width / 2, tp.height / 2));
        }
      } else if (st.startsWith('Otopark yükselen')) {
        final n = max(3, (en / 1200).round() + 1);
        for (var i = 0; i < n; i++) {
          final x = r.left + r.width * (i + 0.5) / n;
          final b = Rect.fromCenter(center: Offset(x, zemin - r.height * 0.2), width: 18, height: r.height * 0.4);
          c.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(8)), koyu);
          c.drawRect(Rect.fromLTWH(b.left, b.top + 8, b.width, 5), Paint()..color = const Color(0xFFF59E0B));
          okCiz(Offset(x + 18, zemin - 6), Offset(x + 18, b.top));
        }
      } else if (st.startsWith('Fotoselli')) {
        final ust = r.top + 16;
        c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, ust), Paint()..color = renk);
        c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, ust), Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5);
        final w = r.width / 4;
        for (var i = 0; i < 4; i++) {
          final g = Rect.fromLTWH(r.left + w * i + 2, ust + 2, w - 4, zemin - ust - 2);
          c.drawRect(g, Paint()..color = const Color(0x6638BDF8));
          c.drawRect(g, Paint()..color = renk..style = PaintingStyle.stroke..strokeWidth = 3);
        }
        okCiz(Offset(r.center.dx - 8, r.center.dy), Offset(r.center.dx - w * 0.8, r.center.dy));
        okCiz(Offset(r.center.dx + 8, r.center.dy), Offset(r.center.dx + w * 0.8, r.center.dy));
      } else if (st.startsWith('Yana kayar')) {
        final g = Rect.fromLTRB(r.left, r.top + r.height * 0.3, r.right - r.width * 0.15, zemin - 6);
        for (var x = g.left; x <= g.right; x += 10) {
          c.drawLine(Offset(x, g.top), Offset(x, g.bottom), Paint()..color = renk..strokeWidth = 3);
        }
        c.drawRect(g, Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 3);
        c.drawRect(Rect.fromLTWH(g.right + 6, g.top - 10, 14, g.height + 16), koyu);
        okCiz(Offset(g.center.dx - 30, g.top - 12), Offset(g.center.dx + 30, g.top - 12));
      } else {
        final ust = r.top + 18;
        c.drawRect(Rect.fromLTRB(r.left - 3, r.top, r.right + 3, ust), Paint()..color = renk);
        c.drawRect(Rect.fromLTRB(r.left - 3, r.top, r.right + 3, ust), Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5);
        final a = Rect.fromLTRB(r.left + 7, ust, r.right - 7, zemin);
        c.drawRect(a, Paint()..color = renk);
        for (var y = a.top + 9; y < a.bottom; y += 9) {
          c.drawLine(Offset(a.left, y), Offset(a.right, y), Paint()..color = const Color(0x33000000)..strokeWidth = 1.2);
        }
        c.drawRect(Rect.fromLTRB(r.left, ust, r.left + 7, zemin), koyu);
        c.drawRect(Rect.fromLTRB(r.right - 7, ust, r.right, zemin), koyu);
      }
    } else if (sistem == 'kepenk' && korkuluk.length == 3) {
      // Kepenk: üstte kutu, yanlarda ray, yatay lameller; delikli/pencereli görünüm.
      final kutu = !korkuluk[2].startsWith('Kutusuz');
      final ust = r.top + (kutu ? 18 : 4);
      final lam = korkuluk[1];
      final adim = lam.contains('77') || lam.contains('80') || lam.contains('120') ? 12.0 : lam.contains('55') ? 9.0 : 7.0;
      final alan = Rect.fromLTRB(r.left + 7, ust, r.right - 7, r.bottom);
      c.drawRect(alan, Paint()..color = renk);
      final golge = Paint()..color = const Color(0x33000000)..strokeWidth = 1.2;
      final isik = Paint()..color = const Color(0x55FFFFFF)..strokeWidth = 1;
      var i = 0;
      for (var y = alan.top + adim; y < alan.bottom; y += adim) {
        c.drawLine(Offset(alan.left, y), Offset(alan.right, y), golge);
        c.drawLine(Offset(alan.left, y + 1.5), Offset(alan.right, y + 1.5), isik);
        if (korkuluk[0].startsWith('Mikro')) {
          for (var x = alan.left + 4; x < alan.right - 2; x += 4) {
            c.drawCircle(Offset(x, y - adim / 2), 0.9, Paint()..color = const Color(0x88000000));
          }
        } else if (korkuluk[0].startsWith('Pencereli') && i.isOdd) {
          for (var x = alan.left + 8; x < alan.right - 20; x += 26) {
            c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y - adim + 3, 16, adim - 5), const Radius.circular(2)), Paint()..color = const Color(0x8838BDF8));
          }
        }
        i++;
      }
      c.drawRect(alan, Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.2);
      // Yan raylar ve alt profil.
      final ray = Paint()..color = const Color(0xFF475569);
      c.drawRect(Rect.fromLTRB(r.left, ust, r.left + 7, r.bottom), ray);
      c.drawRect(Rect.fromLTRB(r.right - 7, ust, r.right, r.bottom), ray);
      c.drawRect(Rect.fromLTRB(alan.left, r.bottom - 5, alan.right, r.bottom), ray);
      if (kutu) {
        final kr = Rect.fromLTRB(r.left - 3, r.top, r.right + 3, ust);
        c.drawRRect(RRect.fromRectAndCorners(kr, topLeft: const Radius.circular(6), topRight: const Radius.circular(6)), Paint()..color = renk);
        c.drawRRect(RRect.fromRectAndCorners(kr, topLeft: const Radius.circular(6), topRight: const Radius.circular(6)), Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5);
      }
    } else if ((sistem == 'zip_perde' || sistem == 'tavan_zip') && korkuluk.length == 3) {
      // Zip perde: kaset, yan raylar ve kumaş; desenli/şeffaf/blackout farklı görünür; yatayda perspektif.
      final yatay = korkuluk[0].startsWith('Yatay');
      final kumas = korkuluk[1];
      final Color kc = kumas.startsWith('Blackout') ? const Color(0xFF1E293B) : kumas.startsWith('Şeffaf') ? const Color(0x3393C5FD) : const Color(0xFF64748B);
      final kasetP = Paint()..color = renk;
      final kenar = Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5;
      Path alan;
      if (yatay) {
        final d = r.height * 0.35;
        alan = Path()..moveTo(r.left + d, r.top)..lineTo(r.right - d, r.top)..lineTo(r.right, r.bottom)..lineTo(r.left, r.bottom)..close();
      } else {
        alan = Path()..addRect(Rect.fromLTRB(r.left + 6, r.top + 14, r.right - 6, r.bottom));
      }
      c.drawPath(alan, Paint()..color = kc.withValues(alpha: kumas.startsWith('Şeffaf') ? 0.25 : 0.85));
      if (kumas.startsWith('Desenli')) {
        c.save();
        c.clipPath(alan);
        final d1 = Paint()..color = const Color(0xFFF59E0B);
        final d2 = Paint()..color = const Color(0xFFF1F5F9);
        var sat = 0;
        for (var yy = r.top + 18; yy < r.bottom; yy += 16) {
          for (var xx = r.left + (sat.isEven ? 8 : 16); xx < r.right; xx += 16) {
            c.drawCircle(Offset(xx, yy), 3.5, sat.isEven ? d1 : d2);
          }
          sat++;
        }
        c.restore();
      } else if (!kumas.startsWith('Şeffaf')) {
        c.save();
        c.clipPath(alan);
        final doku = Paint()..color = const Color(0x22FFFFFF)..strokeWidth = 1;
        for (var yy = r.top; yy < r.bottom; yy += 3) {
          c.drawLine(Offset(r.left, yy), Offset(r.right, yy), doku);
        }
        c.restore();
      }
      c.drawPath(alan, kenar);
      if (yatay) {
        final d = r.height * 0.35;
        c.drawRect(Rect.fromLTRB(r.left + d - 4, r.top - 8, r.right - d + 4, r.top), kasetP);
        c.drawLine(Offset(r.left + d, r.top), Offset(r.left, r.bottom), Paint()..color = const Color(0xFF475569)..strokeWidth = 4);
        c.drawLine(Offset(r.right - d, r.top), Offset(r.right, r.bottom), Paint()..color = const Color(0xFF475569)..strokeWidth = 4);
        final y = r.center.dy;
        c.drawLine(Offset(r.center.dx, r.top + 10), Offset(r.center.dx, y + 20), ince);
        c.drawLine(Offset(r.center.dx - 5, y + 14), Offset(r.center.dx, y + 20), ince);
        c.drawLine(Offset(r.center.dx + 5, y + 14), Offset(r.center.dx, y + 20), ince);
      } else {
        c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, r.top + 14), kasetP);
        c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, r.top + 14), kenar);
        c.drawRect(Rect.fromLTRB(r.left, r.top + 14, r.left + 6, r.bottom), Paint()..color = const Color(0xFF475569));
        c.drawRect(Rect.fromLTRB(r.right - 6, r.top + 14, r.right, r.bottom), Paint()..color = const Color(0xFF475569));
        c.drawRect(Rect.fromLTRB(r.left + 6, r.bottom - 5, r.right - 6, r.bottom), Paint()..color = renk);
      }
      if (korkuluk[2].startsWith('Motor')) {
        final m = Offset(r.right - 10, r.top + 7);
        c.drawCircle(m, 7, Paint()..color = const Color(0xFF0369A1));
        final tp = TextPainter(text: const TextSpan(text: 'M', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
        tp.paint(c, m - Offset(tp.width / 2, tp.height / 2));
      }
    } else if (sistem == 'ruzgar_kirici' && korkuluk.length == 2) {
      // Rüzgar kırıcı: altta 10 mm ön sabit cam, üstte 8 mm hareketli cam; istenirse önde saksılık.
      final saksi = korkuluk[0].contains('saksı');
      final zemin = r.bottom - 2;
      final ust = r.top + 6;
      final sabitUst = ust + (zemin - ust) * 0.5;
      final n = max(1, (en / 1000).round());
      final cam = Paint()..color = const Color(0x5538BDF8);
      final dikme = Paint()..color = renk..strokeWidth = 5;
      final koyu = Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5;
      for (var i = 0; i < n; i++) {
        final x0 = r.left + r.width * i / n, x1 = r.left + r.width * (i + 1) / n;
        final sabit = Rect.fromLTRB(x0 + 3, sabitUst, x1 - 3, zemin);
        final hareketli = Rect.fromLTRB(x0 + 7, ust, x1 - 7, sabitUst + 10);
        c.drawRect(hareketli, cam);
        c.drawRect(hareketli, koyu);
        c.drawRect(sabit, Paint()..color = const Color(0x7738BDF8));
        c.drawRect(sabit, koyu..strokeWidth = 2.5);
        koyu.strokeWidth = 1.5;
        if (korkuluk[1] != 'Sabit') {
          final ax = hareketli.center.dx;
          c.drawLine(Offset(ax, sabitUst - 6), Offset(ax, ust + 12), ince);
          c.drawLine(Offset(ax - 5, ust + 18), Offset(ax, ust + 12), ince);
          c.drawLine(Offset(ax + 5, ust + 18), Offset(ax, ust + 12), ince);
          c.drawLine(Offset(ax, sabitUst + 18), Offset(ax, zemin - 8), ince);
          c.drawLine(Offset(ax - 5, zemin - 14), Offset(ax, zemin - 8), ince);
          c.drawLine(Offset(ax + 5, zemin - 14), Offset(ax, zemin - 8), ince);
        }
      }
      for (var i = 0; i <= n; i++) {
        final x = (r.left + r.width * i / n).clamp(r.left + 2, r.right - 2);
        c.drawLine(Offset(x, ust - 4), Offset(x, zemin), dikme);
      }
      final yazi = TextPainter(text: const TextSpan(text: 'hareketli 8 mm  ·  ön sabit 10 mm', style: TextStyle(fontSize: 9, color: Color(0xFF334155))), textDirection: TextDirection.ltr)..layout();
      yazi.paint(c, Offset(r.left + 4, ust - 16));
      if (saksi) {
        // Önde saksılık: kutu ve bitkiler.
        final sk = Rect.fromLTRB(r.left, zemin - (zemin - ust) * 0.28, r.right, zemin + 2);
        c.drawRect(sk, Paint()..color = renk);
        c.drawRect(sk, koyu);
        final yaprak = Paint()..color = const Color(0xFF16A34A);
        for (var x = sk.left + 10; x < sk.right - 6; x += 16) {
          c.drawOval(Rect.fromCenter(center: Offset(x, sk.top - 4), width: 14, height: 10), yaprak);
          c.drawOval(Rect.fromCenter(center: Offset(x + 6, sk.top - 9), width: 10, height: 8), yaprak);
        }
      }
    } else if (sistem == 'giyotin') {
      // Giyotin: üst üste 3 yatay panel, yukarı ok.
      for (var i = 1; i < panel; i++) {
        final y = r.top + r.height * i / panel;
        c.drawLine(Offset(r.left, y), Offset(r.right, y), p..strokeWidth = 4);
      }
      // L/U giyotin: cephe ayrımları.
      if (cepheler.length > 1) {
        final top = cepheler.fold<int>(0, (a, b) => a + b);
        var acc = 0;
        for (var i = 0; i < cepheler.length - 1; i++) {
          acc += cepheler[i];
          final cx = r.left + r.width * acc / max(1, top);
          c.drawLine(Offset(cx, r.top - 6), Offset(cx, r.bottom + 6), Paint()..color = const Color(0xFF0F172A)..strokeWidth = 4);
        }
      }
      final x = r.center.dx, y0 = r.bottom - 10, y1 = r.top + r.height / panel;
      c.drawLine(Offset(x, y0), Offset(x, y1), ince);
      c.drawLine(Offset(x - 6, y1 + 8), Offset(x, y1), ince);
      c.drawLine(Offset(x + 6, y1 + 8), Offset(x, y1), ince);
    } else if (sistem == 'surme_balkon' || sistem == 'cam_balkon') {
      // Sabit doğrama bandı (alt/üst), kalan alan cam paneller.
      var pr = r;
      void sabitCiz(Rect sr) {
        c.drawRect(sr, Paint()..color = const Color(0x2238BDF8));
        c.drawRect(sr.deflate(4), ince);
        c.drawLine(Offset(sr.left, sr.top), Offset(sr.right, sr.top), p..strokeWidth = 4);
        c.drawLine(Offset(sr.left, sr.bottom), Offset(sr.right, sr.bottom), p..strokeWidth = 4);
      }
      if (sabitDog.contains('Altta')) {
        final bant = r.height * altSabit.clamp(0.02, 0.6);
        sabitCiz(Rect.fromLTRB(r.left, r.bottom - bant, r.right, r.bottom));
        pr = Rect.fromLTRB(pr.left, pr.top, pr.right, pr.bottom - bant);
      }
      if (sabitDog.contains('Üstte') || sabitDog.contains('üstte')) {
        final bant = r.height * ustSabit.clamp(0.02, 0.6);
        sabitCiz(Rect.fromLTRB(r.left, r.top, r.right, r.top + bant));
        pr = Rect.fromLTRB(pr.left, pr.top + bant, pr.right, pr.bottom);
      }
      // Cepheler ayrı ayrı (L/U), aralarında boşluk; camlar cephe enine göre dağıtılır.
      final cs = cepheler.length > 1 ? cepheler : [en.round()];
      final top = cs.fold<int>(0, (a, b) => a + b).clamp(1, 1 << 30);
      const bosluk = 14.0;
      final kullan = pr.width - bosluk * (cs.length - 1);
      final dagilim = camDagit(panel, cs);
      final camlar = <Rect>[];
      var x = pr.left;
      for (var i = 0; i < cs.length; i++) {
        final fw = kullan * cs[i] / top;
        final fr = Rect.fromLTWH(x, pr.top, fw, pr.height);
        if (i > 0) {
          // Cephe ayrımı: köşe dikmesi ve eksik olmayan kasa.
          c.drawRect(Rect.fromLTRB(x - bosluk, r.top, x, r.bottom), Paint()..color = Colors.white);
          c.drawLine(Offset(x - bosluk / 2, r.top - 6), Offset(x - bosluk / 2, r.bottom + 6), Paint()..color = const Color(0xFF0F172A)..strokeWidth = 3);
        }
        final tp = TextPainter(text: TextSpan(text: '${i + 1}. cephe ${cs[i]}', style: const TextStyle(fontSize: 10, color: Color(0xFF0F172A))), textDirection: TextDirection.ltr)..layout();
        tp.paint(c, Offset(fr.center.dx - tp.width / 2, fr.top + 2));
        final n = max(1, dagilim[i]);
        for (var j = 0; j < n; j++) {
          camlar.add(Rect.fromLTWH(fr.left + fr.width * j / n, fr.top, fr.width / n, fr.height));
        }
        x += fw + bosluk;
      }
      for (final cr0 in camlar) {
        final cr = cr0.deflate(3);
        c.drawRect(cr, Paint()..color = const Color(0x3338BDF8));
        c.drawRect(cr, ince);
      }
      // Orta kayıt: alttan verilen yükseklikte yatay profil.
      if (ortaKayit > 0) {
        final y = (r.bottom - r.height * ortaKayit).clamp(pr.top + 4, pr.bottom - 4);
        for (final cr in camlar) {
          c.drawLine(Offset(cr.left + 3, y), Offset(cr.right - 3, y), p..strokeWidth = 4);
        }
      }
      // Açılım: kanat baştaki cam (toplanma tarafı), oklar yönü gösterir.
      final sol = acilim.startsWith('Sola'), iki = acilim.startsWith('İki');
      final kanatlar = <int>{if (sol || iki) 0, if (!sol || iki) camlar.length - 1};
      for (var i = 0; i < camlar.length; i++) {
        final cr = camlar[i];
        final d = sol ? -1 : iki ? (i < camlar.length / 2 ? -1 : 1) : 1;
        if (kanatlar.contains(i)) {
          c.drawRect(cr.deflate(3), Paint()..color = const Color(0xFF0369A1)..style = PaintingStyle.stroke..strokeWidth = 3);
          final tp = TextPainter(text: const TextSpan(text: 'kanat', style: TextStyle(fontSize: 9, color: Color(0xFF0369A1))), textDirection: TextDirection.ltr)..layout();
          tp.paint(c, Offset(cr.center.dx - tp.width / 2, cr.top + 6));
        }
        final y = cr.center.dy, a = cr.left + cr.width * 0.2, b = cr.right - cr.width * 0.2, uc = d > 0 ? b : a;
        c.drawLine(Offset(a, y), Offset(b, y), ince);
        c.drawLine(Offset(uc - 6 * d, y - 5), Offset(uc, y), ince);
        c.drawLine(Offset(uc - 6 * d, y + 5), Offset(uc, y), ince);
      }
    }
    for (final (i, b) in (sistem == 'giyotin' || korkulukMu || sistem.contains('balkon') ? <Rect>[] : kanatlar).indexed) {
      final kanat = i < kanatAdlari.length ? kanatAdlari[i] : this.kanat;
      final sabit = kanat.startsWith('Sabit') || kanat.startsWith('Lambiri');
      final kb = b.deflate(7);
      if (!sabit && kb.width > 8 && kb.height > 8) {
        // Kanat profili: kasanın içinde ayrı çerçeve.
        c.drawRect(kb, Paint()
          ..color = renk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5);
        c.drawRect(kb.inflate(2.5), hat);
        c.drawRect(kb.deflate(2.5), hat);
      }
      kanatSembolu(c, sabit ? b.deflate(5) : kb.deflate(3), kanat, ince);
    }
    if (jaluzi > 0) {
      // Cam içi jaluzi: ince yatay lameller; motorluda "M" rozeti.
      final lam = Paint()
        ..color = const Color(0x8894A3B8)
        ..strokeWidth = 2;
      for (var yy = r.top + 6; yy < r.bottom - 4; yy += 6) {
        c.drawLine(Offset(r.left + 6, yy), Offset(r.right - 6, yy), lam);
      }
    }
    c.restore();
    if (jaluzi > 0) {
      final m = Offset(r.right - 12, r.top - 12);
      c.drawCircle(m, 9, Paint()..color = const Color(0xFF0369A1));
      final tp = TextPainter(text: TextSpan(text: jaluzi == 2 ? 'M' : 'J', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, m - Offset(tp.width / 2, tp.height / 2));
    }
      // Kuş bakışı plan (sol üst): düz, L veya U.
      if (cepheler.length > 1 && (sistem.contains('balkon') || sistem == 'giyotin')) {
        const o = Offset(8, 8);
        final plan = Path()..moveTo(o.dx, o.dy + 22)..lineTo(o.dx, o.dy)..lineTo(o.dx + 30, o.dy);
        if (cepheler.length > 2) plan.lineTo(o.dx + 30, o.dy + 22);
        c.drawRect(Rect.fromLTWH(o.dx - 4, o.dy - 4, 38, 30), Paint()..color = Colors.white);
        c.drawPath(plan, Paint()..color = const Color(0xFF0369A1)..style = PaintingStyle.stroke..strokeWidth = 3);
      }
    final tp = TextPainter(
      text: TextSpan(text: '${en.round()} × ${boy.round()} mm', style: const TextStyle(color: soluk, fontSize: 11)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset((s.width - tp.width) / 2, r.bottom + 4));
  }

  Rect _mmRect((double, double, double, double) m, Rect r, double olcek) {
    final dy = r.height / boy;
    return Rect.fromLTRB(r.left + m.$1 * olcek, r.top + m.$2 * dy, r.left + m.$3 * olcek, r.top + m.$4 * dy);
  }

  /// Kış bahçesi: döndürülebilir eksenometrik görünüm; duvarlar, cepheler, eğimli çatı, kapı, orta kayıt.
  void _kisBahcesiCiz(Canvas c, Size s, List<String> v) {
    final cati = v[1];
    final onY = double.tryParse(v[6]) ?? 2200, arY = double.tryParse(v[7]) ?? 2800, der = max(500.0, double.tryParse(v[8]) ?? 3000);
    final bolme = max(1, int.tryParse(v[9]) ?? 3);
    final th = double.tryParse(v[10]) ?? 0.5;
    final pergola = v[0].startsWith('Pergola'), lTip = v[0].contains('(L)'), tipA = v[0].contains('Tip A');
    final kapiYeri = pergola ? 'Yok' : v[11], kapiTipi = v[12], orta = v[13] == 'Var';
    final ara = [for (final t in v[14].split(',')) ?double.tryParse(t)]..removeWhere((x) => x <= 0 || x >= en);
    ara.sort();
    final ct = cos(th), st = sin(th);
    (double, double) ham(double x, double d, double h) => (x * ct + d * st, -(h + (d * ct - x * st) * 0.32));
    final kose = [for (final x in [0.0, en]) for (final d in [0.0, der]) for (final h in [0.0, d == 0 ? onY : arY]) ham(x, d, h)];
    final minX = kose.map((e) => e.$1).reduce(min), maxX = kose.map((e) => e.$1).reduce(max);
    final minY = kose.map((e) => e.$2).reduce(min), maxY = kose.map((e) => e.$2).reduce(max);
    final o = min((s.width - 60) / (maxX - minX), (s.height - 36) / (maxY - minY));
    final ox = (s.width - (maxX - minX) * o) / 2 - minX * o, oy = (s.height - (maxY - minY) * o) / 2 - minY * o;
    Offset p(double x, double d, double h) {
      final (a, b) = ham(x, d, h);
      return Offset(ox + a * o, oy + b * o);
    }
    double derinlik(double x, double d) => d * ct - x * st;
    double hAt(double d) => onY + (arY - onY) * d / der;
    // Plan: pergola köşe tipinde L, diğerlerinde dikdörtgen.
    final planlar = lTip ? [(0.0, en, 0.0, der * 0.5), (en * 0.5, en, der * 0.5, der)] : [(0.0, en, 0.0, der)];
    // Zemin gölgesi (ışık sol üstten).
    for (final (x0, x1, d0, d1) in planlar) {
      final g = Path()..addPolygon([p(x0 + 250, d0 - 150, 0), p(x1 + 250, d0 - 150, 0), p(x1 + 250, d1 - 150, 0), p(x0 + 250, d1 - 150, 0)], true);
      c.drawPath(g, Paint()..color = const Color(0x2A0F172A)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    }
    const antrasit = Color(0xFF3F4650);
    final hatP = Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    // Kutu profil dikme: görünen yüzleri açık/koyu tonla çizilir.
    void direk(double x, double d, double h, [double w = 110]) {
      final yz = <(double, List<Offset>, Color)>[
        (derinlik(x, d - w / 2), [p(x - w / 2, d - w / 2, 0), p(x + w / 2, d - w / 2, 0), p(x + w / 2, d - w / 2, h), p(x - w / 2, d - w / 2, h)], const Color(0xFF4B5563)),
        (derinlik(x, d + w / 2), [p(x - w / 2, d + w / 2, 0), p(x + w / 2, d + w / 2, 0), p(x + w / 2, d + w / 2, h), p(x - w / 2, d + w / 2, h)], const Color(0xFF4B5563)),
        (derinlik(x - w / 2, d), [p(x - w / 2, d - w / 2, 0), p(x - w / 2, d + w / 2, 0), p(x - w / 2, d + w / 2, h), p(x - w / 2, d - w / 2, h)], const Color(0xFF2B3038)),
        (derinlik(x + w / 2, d), [p(x + w / 2, d - w / 2, 0), p(x + w / 2, d + w / 2, 0), p(x + w / 2, d + w / 2, h), p(x + w / 2, d - w / 2, h)], const Color(0xFF2B3038)),
      ]..sort((a, b) => b.$1.compareTo(a.$1));
      for (final f in yz.skip(2)) {
        c.drawPath(Path()..addPolygon(f.$2, true), Paint()..color = f.$3);
      }
    }
    if (pergola) {
      // Pergola: arka duvar (Tip A), dikmeler, kiriş çerçevesi ve lameller.
      if (tipA) {
        final w = Path()..addPolygon([p(-300, der, 0), p(en + 300, der, 0), p(en + 300, der, arY + 500), p(-300, der, arY + 500)], true);
        c.drawPath(w, Paint()..color = const Color(0xFFE5E7EB));
        c.drawPath(w, hatP);
      }
      final dikmeler = <(double, double)>{};
      for (final (x0, x1, d0, d1) in planlar) {
        for (final x in [x0, x1]) {
          for (final d in [d0, d1]) {
            if (tipA && d == der) continue;
            dikmeler.add((x, d));
          }
        }
      }
      if (lTip) dikmeler.remove((en * 0.5, der * 0.5));
      final sirali = dikmeler.toList()..sort((a, b) => derinlik(b.$1, b.$2).compareTo(derinlik(a.$1, a.$2)));
      for (final (x, d) in sirali.where((e) => derinlik(e.$1, e.$2) > derinlik(en / 2, der / 2))) {
        direk(x, d, hAt(d));
      }
      for (final (x0, x1, d0, d1) in planlar) {
        final ust = [p(x0, d0, hAt(d0)), p(x1, d0, hAt(d0)), p(x1, d1, hAt(d1)), p(x0, d1, hAt(d1))];
        final alt = [for (final (x, d) in [(x0, d0), (x1, d0), (x1, d1), (x0, d1)]) p(x, d, hAt(d) - 200)];
        // Kiriş bandı (ön ve yanlar).
        for (var i = 0; i < 4; i++) {
          final j = (i + 1) % 4;
          c.drawPath(Path()..addPolygon([alt[i], alt[j], ust[j], ust[i]], true), Paint()..color = i.isEven ? antrasit : const Color(0xFF2B3038));
        }
        c.drawPath(Path()..addPolygon(ust, true), Paint()..color = const Color(0xFF6B7280));
        c.save();
        c.clipPath(Path()..addPolygon(ust, true));
        for (var d = d0 + 90; d < d1; d += 160) {
          c.drawLine(p(x0, d, hAt(d)), p(x1, d, hAt(d)), Paint()..color = const Color(0xFF374151)..strokeWidth = max(2.0, 90 * o));
          c.drawLine(p(x0, d + 50, hAt(d + 50)), p(x1, d + 50, hAt(d + 50)), Paint()..color = const Color(0x55FFFFFF)..strokeWidth = 1);
        }
        c.restore();
      }
      for (final (x, d) in sirali.where((e) => derinlik(e.$1, e.$2) <= derinlik(en / 2, der / 2))) {
        direk(x, d, hAt(d) - 200);
      }
      final ts2 = const TextStyle(fontSize: 10, color: Color(0xFF334155));
      final tp = TextPainter(text: TextSpan(text: '${en.round()} × ${der.round()} · h ${onY.round()}   ↔ döndür', style: ts2), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, Offset(8, s.height - 16));
      return;
    }
    final hat = Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    final profil = Paint()..color = renk..strokeWidth = 4..strokeCap = StrokeCap.round;
    void yaz2(String t, Offset at) {
      final tp = TextPainter(text: TextSpan(text: t, style: const TextStyle(fontSize: 9, color: Color(0xFF0369A1))), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, at - Offset(tp.width / 2, tp.height / 2));
    }
    void yuz(List<Offset> k, String tip, bool kapi) {
      final path = Path()..addPolygon(k, true);
      if (tip == 'Duvar') {
        c.drawPath(path, Paint()..color = const Color(0xFFE2E8F0));
        c.save();
        c.clipPath(path);
        final t = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 1;
        for (var i = -600.0; i < s.width + 300; i += 10) {
          c.drawLine(Offset(i, 0), Offset(i + 300, 300), t);
        }
        c.restore();
      } else if (tip != 'Açık (boş)') {
        c.drawPath(path, Paint()..color = tip == 'Zip perde' ? const Color(0xAA475569) : const Color(0x5538BDF8));
        c.save();
        c.clipPath(path);
        final ince2 = Paint()..color = const Color(0xFF64748B)..strokeWidth = 1.5;
        if (tip == 'Giyotin') {
          for (var i = 1; i < 3; i++) {
            c.drawLine(Offset.lerp(k[0], k[3], i / 3)!, Offset.lerp(k[1], k[2], i / 3)!, ince2..strokeWidth = 2.5);
          }
        } else if (tip == 'Zip perde') {
          for (var i = 1; i < 40; i++) {
            c.drawLine(Offset.lerp(k[0], k[3], i / 40)!, Offset.lerp(k[1], k[2], i / 40)!, Paint()..color = const Color(0x22FFFFFF));
          }
        } else {
          final n = tip == 'Katlanır cam balkon' ? 6 : tip == 'Sürme' || tip == 'Kaldır-sür' ? 4 : 3;
          for (var i = 1; i < n; i++) {
            c.drawLine(Offset.lerp(k[0], k[1], i / n)!, Offset.lerp(k[3], k[2], i / n)!, ince2..strokeWidth = tip.contains('doğrama') ? 3 : 1.5);
          }
        }
        if (orta && tip != 'Zip perde') {
          c.drawLine(Offset.lerp(k[0], k[3], 0.38)!, Offset.lerp(k[1], k[2], 0.38)!, Paint()..color = renk..strokeWidth = 4);
          c.drawLine(Offset.lerp(k[0], k[3], 0.38)!, Offset.lerp(k[1], k[2], 0.38)!, Paint()..color = const Color(0xFF64748B)..strokeWidth = 1);
        }
        c.restore();
      }
      if (kapi) {
        // Kapı: yüzün ortasında, tabandan yukarı.
        Offset q(double u, double w) => Offset.lerp(Offset.lerp(k[0], k[1], u)!, Offset.lerp(k[3], k[2], u)!, w)!;
        final cift = kapiTipi.contains('çift') || kapiTipi.contains('kayar');
        // Ön cephede ara kutu profil varsa kapı en sağdaki bölmeye oturur.
        final b0 = kapiYeri == 'Ön' && ara.isNotEmpty ? ara.last / en : 0.0;
        final bw = 1 - b0;
        final a0 = b0 + bw * (b0 > 0 ? 0.08 : cift ? 0.32 : 0.4), a1 = b0 + bw * (b0 > 0 ? 0.92 : cift ? 0.68 : 0.6);
        final kp = Path()..addPolygon([q(a0, 0), q(a1, 0), q(a1, 0.85), q(a0, 0.85)], true);
        c.drawPath(kp, Paint()..color = const Color(0xFFE0F2FE));
        c.drawPath(kp, Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 3);
        if (cift) c.drawLine(q((a0 + a1) / 2, 0), q((a0 + a1) / 2, 0.85), Paint()..color = const Color(0xFF334155)..strokeWidth = 2);
        if (kapiTipi.startsWith('Otomatik')) c.drawCircle(q((a0 + a1) / 2, 0.9), 3, Paint()..color = const Color(0xFFDC2626));
      }
      c.drawPath(path, hat);
      // Yan cephede sistem seçilince üstteki eğimli üçgen otomatik eğimli sabit doğrama olur.
      final yanX = k[0] == p(0, der, 0) ? 0.0 : k[0] == p(en, 0, 0) ? en : null;
      if (yanX != null && tip != 'Duvar' && tip != 'Açık (boş)' && arY > onY) {
        final u = Path()..addPolygon([p(yanX, 0, onY), p(yanX, der, onY), p(yanX, der, arY)], true);
        c.drawPath(u, Paint()..color = const Color(0x5538BDF8));
        c.drawPath(u, Paint()..color = renk..style = PaintingStyle.stroke..strokeWidth = 3);
        c.drawLine(p(yanX, der / 2, onY), p(yanX, der / 2, hAt(der / 2)), Paint()..color = renk..strokeWidth = 2);
      }
    }
    final yuzler = <(double, List<Offset>, String, bool)>[
      (derinlik(en / 2, 0), [p(0, 0, 0), p(en, 0, 0), p(en, 0, onY), p(0, 0, onY)], v[2], kapiYeri == 'Ön'),
      (derinlik(0, der / 2), v[3] == 'Duvar' ? [p(0, der, 0), p(0, 0, 0), p(0, 0, onY), p(0, der, arY)] : [p(0, der, 0), p(0, 0, 0), p(0, 0, onY), p(0, der, onY)], v[3], kapiYeri == 'Sol'),
      (derinlik(en, der / 2), v[4] == 'Duvar' ? [p(en, 0, 0), p(en, der, 0), p(en, der, arY), p(en, 0, onY)] : [p(en, 0, 0), p(en, der, 0), p(en, der, onY), p(en, 0, onY)], v[4], kapiYeri == 'Sağ'),
      (derinlik(en / 2, der), [p(en, der, 0), p(0, der, 0), p(0, der, arY), p(en, der, arY)], v[5], false),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    for (final y in yuzler.take(2)) {
      yuz(y.$2, y.$3, y.$4);
    }
    // Çatı.
    final catiK = [p(0, 0, onY), p(en, 0, onY), p(en, der, arY), p(0, der, arY)];
    final catiPath = Path()..addPolygon(catiK, true);
    final bio = cati.startsWith('Alüminyum'), tente = cati.startsWith('Otomatik'), sandvic = cati.startsWith('Demir');
    c.drawPath(catiPath, Paint()..color = tente ? const Color(0xCCF1F5F9) : sandvic ? const Color(0xFFB91C1C) : bio ? renk.withValues(alpha: 0.9) : const Color(0x6638BDF8));
    c.save();
    c.clipPath(catiPath);
    if (bio || sandvic) {
      for (var x = sandvic ? 120.0 : 0.0; x < en && sandvic; x += 240) {
        c.drawLine(p(x, 0, onY), p(x, der, arY), Paint()..color = const Color(0x55000000)..strokeWidth = 2);
      }
      for (var d = 150.0; d < der && bio; d += 180) {
        c.drawLine(p(0, d, hAt(d)), p(en, d, hAt(d)), Paint()..color = const Color(0xFF64748B)..strokeWidth = 2);
      }
    } else if (tente) {
      var i = 0;
      for (var x = 0.0; x < en; x += 250) {
        if (i.isEven) c.drawPath(Path()..addPolygon([p(x, 0, onY), p(min(x + 250, en), 0, onY), p(min(x + 250, en), der, arY), p(x, der, arY)], true), Paint()..color = const Color(0x5594A3B8));
        i++;
      }
    } else {
      for (var i = 1; i < bolme; i++) {
        final x = en * i / bolme;
        c.drawLine(p(x, 0, onY), p(x, der, arY), profil..strokeWidth = 3);
      }
      if (cati.startsWith('Rolling')) {
        final a = p(en * 0.5, der * 0.2, hAt(der * 0.2)), b = p(en * 0.5, der * 0.8, hAt(der * 0.8));
        final okp = Paint()..color = const Color(0xFF0369A1)..strokeWidth = 2;
        c.drawLine(a, b, okp);
        final d = (b - a) / (b - a).distance * 8;
        c.drawLine(b, b - d + Offset(-d.dy, d.dx) * 0.6, okp);
        c.drawLine(b, b - d - Offset(-d.dy, d.dx) * 0.6, okp);
      }
    }
    c.restore();
    c.drawPath(catiPath, hat);
    if (sandvic) {
      // Önde oluk ve demir konstrüksiyon.
      c.drawLine(p(-60, 0, onY - 40), p(en + 60, 0, onY - 40), Paint()..color = const Color(0xFF475569)..strokeWidth = 6);
    }
    for (final y in yuzler.skip(2)) {
      yuz(y.$2, y.$3, y.$4);
    }
    // Köşelerde ve istenen yerlerde kutu profil.
    final kutu = Paint()..color = const Color(0xFF1E293B)..strokeWidth = 7..strokeCap = StrokeCap.square;
    for (final x in [0.0, en]) {
      direk(x, der, arY);
      direk(x, 0, onY);
    }
    for (final x in ara) {
      c.drawLine(p(x, 0, 0), p(x, 0, onY), kutu..strokeWidth = 5);
      yaz2('${x.round()}', p(x, 0, 0) + const Offset(0, 20));
    }
    c.drawLine(p(0, 0, onY), p(en, 0, onY), profil..strokeWidth = 6);
    final ts = const TextStyle(fontSize: 10, color: Color(0xFF334155));
    void yaz(String t, Offset at) {
      final tp = TextPainter(text: TextSpan(text: t, style: ts), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, at - Offset(tp.width / 2, tp.height / 2));
    }
    yaz('${en.round()}', p(en / 2, 0, 0) + const Offset(0, 9));
    yaz('ön ${onY.round()}', p(0, 0, onY / 2) - const Offset(24, 0));
    yaz('arka ${arY.round()}', p(en, der, arY / 2) + const Offset(28, 0));
    yaz('↔ döndür', Offset(s.width - 34, 10));
  }

  @override
  bool shouldRepaint(_Cizim o) => o.kanatAdlari.join() != kanatAdlari.join() || o.kanatRect.join() != kanatRect.join() || o.solOran != solOran || o.sagOran != sagOran || o.kirik != kirik || o.pervaz != pervaz || o.sistem != sistem || o.tasarim != tasarim || o.acilim != acilim || o.sabitDog != sabitDog || o.cepheler.join() != cepheler.join() || o.altSabit != altSabit || o.ustSabit != ustSabit || o.ortaKayit != ortaKayit || o.jaluzi != jaluzi || o.korkuluk.join() != korkuluk.join() || o.panel != panel || o.kirikEnOran != kirikEnOran || o.kirikBoyOran != kirikBoyOran || o.en != en || o.boy != boy || o.renk != renk || o.kanat != kanat || o.xler.join() != xler.join() || o.yler.join() != yler.join() || o.en2 != en2 || o.aci != aci || o.panjur != panjur || o.kupeste != kupeste || o.sineklik != sineklik || o.sinekTip != sinekTip || o.dukkanKapi != dukkanKapi || o.zip != zip;
}

class _Sayac extends StatelessWidget {
  const _Sayac({required this.ad, required this.anahtar, required this.deger, required this.degisti});
  final String ad, anahtar;
  final int deger;
  final ValueChanged<int> degisti;

  @override
  Widget build(BuildContext context) => Card(
        child: Row(children: [
          const SizedBox(width: 10),
          Expanded(child: Text(ad, style: const TextStyle(fontSize: 13))),
          IconButton(key: Key('${anahtar}_eksi'), onPressed: deger > 0 ? () => degisti(deger - 1) : null, icon: const Icon(Icons.remove)),
          Text('$deger', key: Key('${anahtar}_sayi'), style: const TextStyle(fontWeight: FontWeight.bold)),
          IconButton(key: Key('${anahtar}_arti'), onPressed: () => degisti(deger + 1), icon: const Icon(Icons.add)),
        ]),
      );
}

/// Kanat / açılım sembolü. Çizgiler menteşe tarafında birleşir.
void kanatSembolu(Canvas c, Rect b, String kanat, Paint p) {
  final i = b.width < 40 ? 2.0 : 4.0;
  final r = b.deflate(i);
  void yan(bool solMentese) => c.drawPath(
      solMentese
          ? (Path()..moveTo(r.right, r.top)..lineTo(r.left, r.center.dy)..lineTo(r.right, r.bottom))
          : (Path()..moveTo(r.left, r.top)..lineTo(r.right, r.center.dy)..lineTo(r.left, r.bottom)),
      p);
  void vasistas() => c.drawPath(Path()..moveTo(r.left, r.bottom)..lineTo(r.center.dx, r.top)..lineTo(r.right, r.bottom), p);
  final sag = kanat.contains('sağ');
  if (kanat.startsWith('Açılır')) {
    yan(!sag);
  } else if (kanat.startsWith('Çift')) {
    yan(!sag);
    vasistas();
  } else if (kanat.startsWith('Vasistas')) {
    vasistas();
  } else if (kanat.startsWith('Kapı')) {
    yan(!sag);
    final kol = Offset(sag ? r.left + r.width * 0.12 : r.right - r.width * 0.12, r.center.dy);
    c.drawLine(kol, kol.translate(0, r.height * 0.08), p..strokeWidth = p.strokeWidth * 2);
    p.strokeWidth = p.strokeWidth / 2;
  } else if (kanat.startsWith('Lambiri')) {
    final dikey = kanat.contains('dikey');
    for (var k = 1; k < 6; k++) {
      final t = k / 6;
      if (dikey) {
        c.drawLine(Offset(r.left + r.width * t, r.top), Offset(r.left + r.width * t, r.bottom), p);
      } else {
        c.drawLine(Offset(r.left, r.top + r.height * t), Offset(r.right, r.top + r.height * t), p);
      }
    }
  } else if (kanat.contains('ür')) {
    final y = r.center.dy, u = r.width * 0.2;
    c.drawLine(Offset(r.left + u, y), Offset(r.right - u, y), p);
    c.drawLine(Offset(r.right - u - u * 0.6, y - u * 0.5), Offset(r.right - u, y), p);
    c.drawLine(Offset(r.right - u - u * 0.6, y + u * 0.5), Offset(r.right - u, y), p);
  }
}

class _KanatIkon extends CustomPainter {
  _KanatIkon(this.ad);
  final String ad;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = mavi
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final r = Offset.zero & s;
    c.drawRect(r.deflate(1), p);
    kanatSembolu(c, r.deflate(1), ad, p);
  }

  @override
  bool shouldRepaint(_KanatIkon o) => o.ad != ad;
}
