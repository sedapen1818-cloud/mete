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
import '../domain/el_cizimi.dart' show cizimGrubu;
import '../domain/hesap.dart';
import '../domain/izgara.dart';
import '../domain/katalog.dart';
import '../domain/ral.dart';
import '../state/uygulama.dart';
import 'seri_secici.dart';
import 'tema.dart';
import 'urun_cizimi.dart';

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
                  final (r, olcek) = UrunCizimi.yerlesim(size, (k.cepheSayisi > 1 ? k.toplamEnMm : k.enMm).toDouble(), dogrusal ? 1000 : k.boyMm.toDouble(), k.aciliMi ? (k.en2Mm ?? 0).toDouble() : 0, UrunCizimi.panjurAdi(k) != 'Yok');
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
                painter: UrunCizimi.kalem(k, renk: _malzemeRenk, kisAci: _kisAci),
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
