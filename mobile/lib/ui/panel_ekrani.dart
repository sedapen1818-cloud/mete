import 'package:flutter/material.dart';

import '../domain/ayarlar.dart';
import '../domain/fiyat_tablosu.dart';
import '../domain/hesap.dart';
import '../domain/katalog.dart';
import '../domain/para.dart';
import '../state/uygulama.dart';
import 'fiyat_yukle_ekrani.dart';
import 'tema.dart';

/// Yönetici paneli: seriler, ürün fiyatları, oranlar ve firma bilgisi.
/// Fiyatlar elle ya da Excel ile girilir.
class PanelEkrani extends StatefulWidget {
  const PanelEkrani({super.key, required this.u});
  final Uygulama u;

  @override
  State<PanelEkrani> createState() => _PanelEkraniState();
}

class _PanelEkraniState extends State<PanelEkrani> {
  late FiyatAyarlari a = widget.u.ayarlar;

  /// Excel yüklenince artar; metin kutuları yeni değerlerle yeniden kurulur.
  int _surum = 0;

  bool get _degisti => a.encode() != widget.u.ayarlar.encode();

  static String _ondalik(double v) => (v == v.roundToDouble() ? '${v.toInt()}' : '$v').replaceAll('.', ',');

  void _yaz(FiyatAyarlari yeni) => setState(() => a = yeni);

  Future<void> _excel() async {
    final y = await Navigator.push<FiyatAyarlari>(context, MaterialPageRoute(builder: (_) => FiyatYukleEkrani(ayarlar: a)));
    if (y == null || !mounted) return;
    setState(() {
      a = y;
      _surum++;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fiyatlar panele yazıldı. Geçerli olması için Kaydet\'e basın.')));
  }

  Future<void> _seriDuzenle(ProfilSeri? s, {bool aluminyum = false}) async {
    final y = await showDialog<FiyatAyarlari>(context: context, builder: (_) => _SeriFormu(ayarlar: a, seri: s, aluminyum: aluminyum));
    if (y != null && mounted) _yaz(y);
  }

  Future<void> _kaydet() async {
    await widget.u.ayarKaydet(a);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _cikis() async {
    final c = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Değişiklikler kaydedilsin mi?'),
        actions: [
          TextButton(key: const Key('cikis_vazgec'), onPressed: () => Navigator.pop(c, false), child: const Text('Kaydetme')),
          FilledButton(key: const Key('cikis_kaydet'), onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (c == null || !mounted) return;
    if (c) return _kaydet();
    Navigator.pop(context);
  }

  /// Kullanıcı tam birim girer (ör. 3500); kuruşa çevrilir.
  Widget _para(String etiket, int kurus, void Function(int) set, {Key? key}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          key: key,
          initialValue: fiyatMetni(kurus),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: etiket, suffixText: a.paraBirimi.sembol),
          onChanged: (v) {
            final x = fiyatOku(v, a.paraBirimi);
            if (x != null) set(x);
          },
        ),
      );

  Widget _yuzde(String etiket, double v, void Function(double) set) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          initialValue: _ondalik(v),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: etiket, suffixText: '%'),
          onChanged: (s) {
            final x = s.trim().isEmpty ? null : yuzdeOku(s);
            if (x != null) set(x);
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final urunler = [for (final u in tumUrunler.values) if (u.altUrunler.isEmpty) u];
    Widget sayfa(String ad, List<Widget> icerik) => ListView(
          key: PageStorageKey('$ad$_surum'),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: icerik,
        );
    return PopScope(
      canPop: !_degisti,
      onPopInvokedWithResult: (kapandi, _) {
        if (!kapandi) _cikis();
      },
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
      appBar: AppBar(
        title: const Text('Yönetici paneli'),
        actions: [
          TextButton.icon(key: const Key('panel_excel'), onPressed: _excel, icon: const Icon(Icons.upload_file), label: const Text('Excel')),
          const SizedBox(width: 8),
        ],
        bottom: const TabBar(tabs: [Tab(text: 'Seriler'), Tab(text: 'Fiyatlar'), Tab(text: 'Oranlar'), Tab(text: 'Firma')]),
      ),
      body: TabBarView(
        children: [
          sayfa('seri', [
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Text('Eklediğiniz seriler pencere, kapı ve vitrinde aynı listeden seçilir. Seri eklemezseniz ortak fiyat kullanılır.', style: TextStyle(color: soluk, fontSize: 13)),
          ),
          for (final alu in const [false, true]) ...[
            _Baslik(alu ? 'Alüminyum serileri' : 'PVC serileri'),
            for (final x in a.aktifSeriler(aluminyum: alu))
              Card(
                child: ListTile(
                  key: Key('panel_seri_${x.id}'),
                  title: Text(x.ad),
                  subtitle: Text('${paraYaz(x.kurus, a.paraBirimi)} / ${x.birim}${alu ? ' · ${x.gramM > 0 ? '${kgMetni(x.gramM)} kg/m' : 'ortalama ağırlık'}' : ''}'),
                  trailing: const Icon(Icons.edit_outlined, size: 20),
                  onTap: () => _seriDuzenle(x),
                ),
              ),
            OutlinedButton.icon(
              key: Key(alu ? 'seri_ekle_alu' : 'seri_ekle_pvc'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
              onPressed: () => _seriDuzenle(null, aluminyum: alu),
              icon: const Icon(Icons.add),
              label: Text(alu ? 'Alüminyum serisi ekle' : 'PVC serisi ekle'),
            ),
          ],
          ]),
          sayfa('fiyat', [
          const _Baslik('Doğrama (pencere, kapı)'),
          _para('PVC ortak metretül fiyatı', a.pvcMtul, (k) => _yaz(a.kopya(pvcMtul: k)), key: const Key('pvc_mtul')),
          _para('Alüminyum ortak kilo fiyatı', a.aluKg, (k) => _yaz(a.kopya(aluKg: k)), key: const Key('alu_kg')),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextFormField(
              initialValue: _ondalik(a.aluKgM),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Alüminyum ortalama ağırlık', suffixText: 'kg/m'),
              onChanged: (v) {
                final g = gramOku(v);
                if (g != null) _yaz(a.kopya(aluKgM: g / 1000));
              },
            ),
          ),
          _para('Cam m² fiyatı (4+16+4 ısıcam baz)', a.camM2, (k) => _yaz(a.kopya(camM2: k))),
          _yuzde('Cam firesi', a.camFirePct, (x) => _yaz(a.kopya(camFirePct: x))),
          const _Baslik('Diğer ürünler (KDV hariç)'),
          for (final urun in urunler.where((u) => u.olcuTipi != OlcuTipi.dograma))
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 2),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(urun.ad, style: const TextStyle(fontWeight: FontWeight.w600))),
                    SegmentedButton<Birim>(
                      segments: [for (final b in Birim.values) ButtonSegment(value: b, label: Text(b.etiket))],
                      selected: {a.fiyat(urun).birim},
                      onSelectionChanged: (s) => setState(() => a = a.kopya(
                            urunFiyatlari: {...a.urunFiyatlari, urun.id: UrunFiyati(s.first, a.fiyat(urun).kurus)},
                          )),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  _para('${a.fiyat(urun).birim.etiket} fiyatı', a.fiyat(urun).kurus,
                      (k) => _yaz(a.kopya(urunFiyatlari: {...a.urunFiyatlari, urun.id: UrunFiyati(a.fiyat(urun).birim, k)})),
                      key: Key('fiyat_${urun.id}')),
                ]),
              ),
            ),
          const _Baslik('Ek fiyatlar (KDV hariç)'),
          for (final e in sabitEtiketleri.entries)
            _para(e.value, a.sabit(e.key), (k) => _yaz(a.kopya(sabitler: {...a.sabitler, e.key: k})), key: Key('sabit_${e.key}')),
          const _Baslik('Giderler'),
          _para('Kumanda (adet başı, kumandalı seçimlerde)', a.kumandaFiyat, (k) => _yaz(a.kopya(kumandaFiyat: k))),
          _para('Aksesuar (adet başı)', a.aksesuarAdet, (k) => _yaz(a.kopya(aksesuarAdet: k))),
          _para('İşçilik (m² başı)', a.iscilikM2, (k) => _yaz(a.kopya(iscilikM2: k))),
          _para('Montaj (adet başı)', a.montajAdet, (k) => _yaz(a.kopya(montajAdet: k))),
          _para('Nakliye (teklif başı)', a.nakliye, (k) => _yaz(a.kopya(nakliye: k))),
          const _Baslik('Seçenek katsayıları'),
          const Text('1 = baz fiyat. Ör. 1,15 seçeneği %15 pahalı yapar.', style: TextStyle(color: soluk, fontSize: 12)),
          for (final urun in urunler)
            if (urun.gruplar.any((g) => g.secenekler.any((x) => x.katsayi != 1.0)))
              ExpansionTile(
                key: Key('katsayi_${urun.id}'),
                title: Text(urun.ad, style: const TextStyle(fontSize: 14)),
                tilePadding: EdgeInsets.zero,
                children: [
                  for (final g in urun.gruplar)
                    for (final x in g.secenekler)
                      if (x.katsayi != 1.0 || a.katsayilar.containsKey('${urun.id}|${g.ad}|${x.ad}'))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(children: [
                            Expanded(child: Text('${g.ad}: ${x.ad}', style: const TextStyle(fontSize: 12))),
                            SizedBox(
                              width: 80,
                              child: TextFormField(
                                initialValue: (a.katsayilar['${urun.id}|${g.ad}|${x.ad}'] ?? x.katsayi).toString().replaceAll('.', ','),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(prefixText: '×', isDense: true),
                                onChanged: (v) {
                                  final d = double.tryParse(v.replaceAll(',', '.'));
                                  if (d != null && d > 0 && d < 20) _yaz(a.kopya(katsayilar: {...a.katsayilar, '${urun.id}|${g.ad}|${x.ad}': d}));
                                },
                              ),
                            ),
                          ]),
                        ),
                ],
              ),
          ]),
          sayfa('oran', [
          const _Baslik('Oranlar'),
          _yuzde('Fire', a.firePct, (x) => _yaz(a.kopya(firePct: x))),
          _yuzde('Kâr', a.karPct, (x) => _yaz(a.kopya(karPct: x))),
          _yuzde('KDV', a.kdvPct, (x) => _yaz(a.kopya(kdvPct: x))),
          TextFormField(
            initialValue: '${a.teklifGecerlilikGun}',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Teklif geçerlilik (gün)'),
            onChanged: (v) {
              final x = int.tryParse(v);
              if (x != null && x > 0 && x < 366) _yaz(a.kopya(teklifGecerlilikGun: x));
            },
          ),
          const SizedBox(height: 8),
          const Text('Fiyatlar örnek değerlerdir; kendi fiyatlarınızı girin.', style: TextStyle(color: soluk, fontSize: 12)),
          ]),
          sayfa('firma', [
          const _Baslik('Firma'),
          TextFormField(
            initialValue: a.firmaAdi,
            decoration: const InputDecoration(labelText: 'Firma adı (teklifte görünür)'),
            onChanged: (v) => _yaz(a.kopya(firmaAdi: v)),
          ),
          const SizedBox(height: 10),
          TextFormField(
            initialValue: a.firmaTelefon,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Firma telefonu'),
            onChanged: (v) => _yaz(a.kopya(firmaTelefon: v)),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<ParaBirimi>(
            initialValue: a.paraBirimi,
            decoration: const InputDecoration(labelText: 'Para birimi'),
            items: [for (final p in ParaBirimi.values) DropdownMenuItem(value: p, child: Text('${p.kod} (${p.sembol})'))],
            onChanged: (p) => _yaz(a.kopya(paraBirimi: p)),
          ),
          const _Baslik('Malzeme kalitesi ve teknik değerler'),
          TextFormField(
            key: const Key('malzeme_bilgisi'),
            initialValue: a.malzemeBilgisi,
            minLines: 4,
            maxLines: 12,
            maxLength: 4000,
            decoration: const InputDecoration(
              hintText: 'Her satıra bir bilgi yazın.\nÖrnek: Profil et kalınlığı: ... mm',
              helperText: 'Teklif PDF\'inin en altına yazılır. Boşsa bölüm çıkmaz.',
            ),
            onChanged: (v) => _yaz(a.kopya(malzemeBilgisi: v)),
          ),
          ]),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            key: const Key('panel_kaydet'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _kaydet,
            child: const Text('Kaydet'),
          ),
        ),
      ),
        ),
      ),
    );
  }
}

class _Baslik extends StatelessWidget {
  const _Baslik(this.t);
  final String t;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
        child: Text(t, style: const TextStyle(color: mavi, fontWeight: FontWeight.w600)),
      );
}

/// PVC ve alüminyum için aynı form; alüminyumda ayrıca profil ağırlığı sorulur.
class _SeriFormu extends StatefulWidget {
  const _SeriFormu({required this.ayarlar, required this.seri, required this.aluminyum});
  final FiyatAyarlari ayarlar;
  final ProfilSeri? seri;
  final bool aluminyum;

  @override
  State<_SeriFormu> createState() => _SeriFormuState();
}

class _SeriFormuState extends State<_SeriFormu> {
  late final bool _alu = widget.seri?.aluminyum ?? widget.aluminyum;
  late final _ad = TextEditingController(text: widget.seri?.ad ?? '');
  late final _fiyat = TextEditingController(text: widget.seri == null ? '' : fiyatMetni(widget.seri!.kurus));
  late final _kg = TextEditingController(text: (widget.seri?.gramM ?? 0) > 0 ? kgMetni(widget.seri!.gramM) : '');
  String? _adHata, _fiyatHata, _kgHata;

  @override
  void dispose() {
    _ad.dispose();
    _fiyat.dispose();
    _kg.dispose();
    super.dispose();
  }

  void _tamam() {
    final a = widget.ayarlar, s = widget.seri;
    final ad = _ad.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final kurus = fiyatOku(_fiyat.text, a.paraBirimi);
    final gram = _kg.text.trim().isEmpty ? 0 : gramOku(_kg.text);
    final ayni = a.seriAdla(ad, aluminyum: _alu);
    setState(() {
      _adHata = ad.isEmpty
          ? 'Seri adını yazın'
          : ayni != null && ayni.id != s?.id && (ayni.aktif || s != null)
              ? 'Bu adla bir seri zaten var'
              : null;
      _fiyatHata = kurus == null || kurus == 0 ? 'Geçerli bir fiyat yazın' : null;
      _kgHata = gram == null ? '0 ile 20 kg/m arasında yazın' : null;
    });
    if (_adHata != null || _fiyatHata != null || _kgHata != null) return;
    Navigator.pop(
      context,
      s == null
          ? a.seriYaz(ad: ad, aluminyum: _alu, kurus: kurus!, gramM: gram)
          : a.kopya(seriler: [for (final x in a.seriler) x.id == s.id ? x.kopya(ad: ad, kurus: kurus, gramM: gram) : x]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pb = widget.ayarlar.paraBirimi.sembol;
    return AlertDialog(
      title: Text('${_alu ? 'Alüminyum' : 'PVC'} serisi ${widget.seri == null ? 'ekle' : 'düzenle'}'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 6),
          TextField(key: const Key('seri_ad'), controller: _ad, maxLength: 80, decoration: InputDecoration(labelText: 'Seri adı', counterText: '', errorText: _adHata)),
          const SizedBox(height: 10),
          TextField(
            key: const Key('seri_fiyat'),
            controller: _fiyat,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: _alu ? 'Kilo fiyatı' : 'Metretül fiyatı', suffixText: '$pb/${_alu ? 'kg' : 'mtül'}', errorText: _fiyatHata),
          ),
          if (_alu) ...[
            const SizedBox(height: 10),
            TextField(
              key: const Key('seri_kg'),
              controller: _kg,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Profil ağırlığı', suffixText: 'kg/m', helperText: 'Boşsa ortalama ağırlık kullanılır', errorText: _kgHata),
            ),
          ],
        ]),
      ),
      actions: [
        if (widget.seri != null)
          TextButton(
            key: const Key('seri_sil'),
            onPressed: () => Navigator.pop(
              context,
              widget.ayarlar.kopya(seriler: [for (final x in widget.ayarlar.seriler) x.id == widget.seri!.id ? x.kopya(aktif: false) : x]),
            ),
            child: Text('Sil', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        FilledButton(key: const Key('seri_tamam'), onPressed: _tamam, child: const Text('Tamam')),
      ],
    );
  }
}
