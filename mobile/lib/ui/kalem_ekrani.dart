import 'package:flutter/material.dart';

import '../domain/hesap.dart';
import '../domain/katalog.dart';
import '../domain/ral.dart';
import '../state/uygulama.dart';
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

  Urun get urun => widget.urun;

  Kalem _kalem() => Kalem(
        id: widget.mevcut?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        urun: urun,
        etiket: _etiket.text.trim().isEmpty ? 'Poz' : _etiket.text.trim(),
        enMm: int.tryParse(_en.text) ?? 0,
        boyMm: urun.olcuTipi == OlcuTipi.dogrusal ? (int.tryParse(_boy.text) ?? 1000) : (int.tryParse(_boy.text) ?? 0),
        adet: int.tryParse(_adet.text) ?? 0,
        secimler: _sec,
        ralKodu: _ral.text,
        arkaDuvarMm: int.tryParse(_duvar.text),
        arkaUcgenMm: int.tryParse(_ucgen.text),
        ozelFiyatKurus: _ozel.text.trim().isEmpty ? null : ((double.tryParse(_ozel.text.replaceAll(',', '.')) ?? 0) * 100).round(),
      );

  String? get _hata => olcuHatasi(urun.olcuTipi, int.tryParse(_en.text), int.tryParse(_boy.text), int.tryParse(_adet.text));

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
          TextField(controller: _etiket, decoration: const InputDecoration(labelText: 'Etiket (ör. Salon)')),
          const SizedBox(height: 12),
          for (final g in urun.gruplar) ...[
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
            const SizedBox(height: 12),
          ],
          if (_kalem().knnMi) ...[
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('arka_duvar'),
                  controller: _duvar,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Arka duvar (mm)', hintText: '2800'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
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
          SizedBox(
            height: 160,
            child: Card(
              child: CustomPaint(
                painter: _Cizim(
                  en: k.enMm.toDouble(),
                  boy: dogrusal ? 1000 : k.boyMm.toDouble(),
                  renk: _ralSecili && ralBul(_ral.text) != null ? Color(ralBul(_ral.text)!.hex) : (_renkHex[renkAdi] ?? soluk),
                  kayit: urun.kanatSayisiGrubu == null ? 0 : (_sec[urun.kanatSayisiGrubu] ?? 0),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            sayi('En (mm)', _en, 'en'),
            const SizedBox(width: 8),
            if (!dogrusal) ...[sayi('Boy (mm)', _boy, 'boy'), const SizedBox(width: 8)],
            sayi('Adet', _adet, 'adet'),
          ]),
          if (hata != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(hata, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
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
                        Expanded(child: Text(s.detay.isEmpty ? s.ad : '${s.ad} (${s.detay})', style: const TextStyle(color: Color(0xFFCBD5E1)))),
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
            if (kalemKesim(k) case final ks?)
              Card(
                child: ExpansionTile(
                  key: const Key('kesim_listesi'),
                  title: Text('Kesim listesi · ${ks.sistem}'),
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
                const Text('Tahmini (KDV hariç)', style: TextStyle(fontSize: 11, color: soluk)),
                Text(r == null ? '—' : paraYaz(r.netKurus, a.paraBirimi),
                    key: const Key('anlik_fiyat'),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: mavi)),
              ]),
            ),
            FilledButton(
              key: const Key('kalem_ekle'),
              style: FilledButton.styleFrom(minimumSize: const Size(140, 52)),
              onPressed: hata != null
                  ? null
                  : () {
                      widget.u.kalemKaydet(_kalem());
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
  _Cizim({required this.en, required this.boy, required this.renk, required this.kayit});
  final double en, boy;
  final Color renk;
  final int kayit;

  @override
  void paint(Canvas c, Size s) {
    if (en <= 0 || boy <= 0) return;
    final olcek = ((s.width - 60) / en).clamp(0.0, (s.height - 40) / boy);
    final w = en * olcek, h = boy * olcek;
    final r = Rect.fromLTWH((s.width - w) / 2, (s.height - h) / 2 - 6, w, h);
    c.drawRect(r, Paint()..color = const Color(0xFF1E3A5F));
    final p = Paint()
      ..color = renk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    c.drawRect(r, p);
    if (kayit >= 1) c.drawLine(r.topCenter, r.bottomCenter, p..strokeWidth = 4);
    if (kayit >= 2) c.drawLine(r.centerLeft, r.centerRight, p..strokeWidth = 4);
    final tp = TextPainter(
      text: TextSpan(text: '${en.round()} × ${boy.round()} mm', style: const TextStyle(color: soluk, fontSize: 11)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset((s.width - tp.width) / 2, r.bottom + 4));
  }

  @override
  bool shouldRepaint(_Cizim o) => o.en != en || o.boy != boy || o.renk != renk || o.kayit != kayit;
}
