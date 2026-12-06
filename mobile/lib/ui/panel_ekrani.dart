import 'package:flutter/material.dart';

import '../domain/ayarlar.dart';
import '../domain/hesap.dart';
import '../domain/katalog.dart';
import '../state/uygulama.dart';
import 'tema.dart';

/// Usta fiyat paneli: ürün birim fiyatları (m² / mtül), giderler, oranlar,
/// para birimi ve firma bilgisi.
class PanelEkrani extends StatefulWidget {
  const PanelEkrani({super.key, required this.u});
  final Uygulama u;

  @override
  State<PanelEkrani> createState() => _PanelEkraniState();
}

class _PanelEkraniState extends State<PanelEkrani> {
  late FiyatAyarlari a = widget.u.ayarlar;

  static double? _say(String s) => double.tryParse(s.replaceAll('.', '').replaceAll(',', '.').trim());

  /// Kullanıcı tam birim girer (ör. 3500); kuruşa çevrilir.
  Widget _para(String etiket, int kurus, void Function(int) set, {Key? key}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          key: key,
          initialValue: (kurus / 100).toStringAsFixed(kurus % 100 == 0 ? 0 : 2),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: etiket, suffixText: a.paraBirimi.sembol),
          onChanged: (v) {
            final x = _say(v);
            if (x != null && x >= 0) set((x * 100).round());
          },
        ),
      );

  Widget _yuzde(String etiket, double v, void Function(double) set) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          initialValue: v.toString(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: etiket, suffixText: '%'),
          onChanged: (s) {
            final x = _say(s);
            if (x != null && x >= 0 && x <= 100) set(x);
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final urunler = tumUrunler.values.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Fiyat paneli')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          const _Baslik('Firma'),
          TextFormField(
            initialValue: a.firmaAdi,
            decoration: const InputDecoration(labelText: 'Firma adı (teklifte görünür)'),
            onChanged: (v) => a = a.kopya(firmaAdi: v),
          ),
          const SizedBox(height: 10),
          TextFormField(
            initialValue: a.firmaTelefon,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Firma telefonu'),
            onChanged: (v) => a = a.kopya(firmaTelefon: v),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<ParaBirimi>(
            initialValue: a.paraBirimi,
            decoration: const InputDecoration(labelText: 'Para birimi'),
            items: [for (final p in ParaBirimi.values) DropdownMenuItem(value: p, child: Text('${p.kod} (${p.sembol})'))],
            onChanged: (p) => setState(() => a = a.kopya(paraBirimi: p)),
          ),
          const _Baslik('Doğrama (pencere, kapı)'),
          _para('PVC ortak metretül fiyatı', a.pvcMtul, (k) => a = a.kopya(pvcMtul: k), key: const Key('pvc_mtul')),
          _para('Alüminyum ortak kilo fiyatı', a.aluKg, (k) => a = a.kopya(aluKg: k), key: const Key('alu_kg')),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextFormField(
              initialValue: '${a.aluKgM}',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Alüminyum ortalama ağırlık', suffixText: 'kg/m'),
              onChanged: (v) {
                final x = _say(v);
                if (x != null && x > 0 && x < 20) a = a.kopya(aluKgM: x);
              },
            ),
          ),
          _para('Cam m² fiyatı (4+16+4 ısıcam baz)', a.camM2, (k) => a = a.kopya(camM2: k)),
          _yuzde('Cam firesi', a.camFirePct, (x) => a = a.kopya(camFirePct: x)),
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
                      (k) => a = a.kopya(urunFiyatlari: {...a.urunFiyatlari, urun.id: UrunFiyati(a.fiyat(urun).birim, k)}),
                      key: Key('fiyat_${urun.id}')),
                ]),
              ),
            ),
          const _Baslik('Ek fiyatlar (KDV hariç)'),
          for (final e in sabitEtiketleri.entries)
            _para(e.value, a.sabit(e.key), (k) => a = a.kopya(sabitler: {...a.sabitler, e.key: k}), key: Key('sabit_${e.key}')),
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
                                  if (d != null && d > 0 && d < 20) a = a.kopya(katsayilar: {...a.katsayilar, '${urun.id}|${g.ad}|${x.ad}': d});
                                },
                              ),
                            ),
                          ]),
                        ),
                ],
              ),
          const _Baslik('Giderler'),
          _para('Kumanda (adet başı, kumandalı seçimlerde)', a.kumandaFiyat, (k) => a = a.kopya(kumandaFiyat: k)),
          _para('Aksesuar (adet başı)', a.aksesuarAdet, (k) => a = a.kopya(aksesuarAdet: k)),
          _para('İşçilik (m² başı)', a.iscilikM2, (k) => a = a.kopya(iscilikM2: k)),
          _para('Montaj (adet başı)', a.montajAdet, (k) => a = a.kopya(montajAdet: k)),
          _para('Nakliye (teklif başı)', a.nakliye, (k) => a = a.kopya(nakliye: k)),
          const _Baslik('Oranlar'),
          _yuzde('Fire', a.firePct, (x) => a = a.kopya(firePct: x)),
          _yuzde('Kâr', a.karPct, (x) => a = a.kopya(karPct: x)),
          _yuzde('KDV', a.kdvPct, (x) => a = a.kopya(kdvPct: x)),
          TextFormField(
            initialValue: '${a.teklifGecerlilikGun}',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Teklif geçerlilik (gün)'),
            onChanged: (v) {
              final x = int.tryParse(v);
              if (x != null && x > 0 && x < 366) a = a.kopya(teklifGecerlilikGun: x);
            },
          ),
          const SizedBox(height: 8),
          const Text('Fiyatlar örnek değerlerdir; kendi fiyatlarınızı girin.', style: TextStyle(color: soluk, fontSize: 12)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            key: const Key('panel_kaydet'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () async {
              await widget.u.ayarKaydet(a);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Kaydet'),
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
