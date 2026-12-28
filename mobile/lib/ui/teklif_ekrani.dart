import 'package:flutter/material.dart';

import '../data/paylas.dart';
import '../data/teklif_pdf.dart';
import '../domain/hesap.dart';
import '../domain/karsilastir.dart';
import '../domain/para.dart';
import '../state/uygulama.dart';
import 'kalem_ekrani.dart';
import 'pdf_ekrani.dart';
import 'tema.dart';
import 'urun_cizimi.dart';

/// 4. adım: teklif özeti, PDF ve WhatsApp.
class TeklifEkrani extends StatefulWidget {
  const TeklifEkrani({super.key, required this.u});
  final Uygulama u;

  @override
  State<TeklifEkrani> createState() => _TeklifEkraniState();
}

class _TeklifEkraniState extends State<TeklifEkrani> {
  late final _musteri = TextEditingController(text: widget.u.musteriAdi);
  late final _tel = TextEditingController(text: widget.u.musteriTelefon);
  late final _iskPct = TextEditingController(text: _y(widget.u.ekler.iskontoPct));
  late final _iskTutar = TextEditingController(text: _k(widget.u.ekler.iskontoKurus));
  late final _ekTutar = TextEditingController(text: _k(widget.u.ekler.ekMaliyetKurus));
  late final _ekAciklama = TextEditingController(text: widget.u.ekler.ekMaliyetAciklama);
  bool _mesgul = false;

  static String _y(double x) => x == 0 ? '' : (x == x.roundToDouble() ? x.toInt().toString() : x.toString());
  static String _k(int k) => k == 0 ? '' : (k % 100 == 0 ? '${k ~/ 100}' : '${k ~/ 100},${(k.abs() % 100).toString().padLeft(2, '0')}');

  void _eklerGuncelle() {
    setState(() {});
    final pct = yuzdeOku(_iskPct.text), isk = tutarOku(_iskTutar.text), ek = tutarOku(_ekTutar.text);
    if (pct == null || isk == null || isk < 0 || ek == null) return;
    u.eklerAyarla(TeklifEkleri(
      iskontoPct: pct,
      iskontoKurus: isk,
      ekMaliyetKurus: ek,
      ekMaliyetAciklama: _ekAciklama.text.trim(),
    ));
  }

  @override
  void dispose() {
    for (final c in [_musteri, _tel, _iskPct, _iskTutar, _ekTutar, _ekAciklama]) {
      c.dispose();
    }
    super.dispose();
  }

  Uygulama get u => widget.u;

  Future<void> _calistir(Future<void> Function() is_) async {
    setState(() => _mesgul = true);
    try {
      await is_();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('İşlem yapılamadı: $e')));
      }
    } finally {
      if (mounted) setState(() => _mesgul = false);
    }
  }

  /// PDF'i hazırlar; önizler ya da doğrudan paylaşım menüsünü açar.
  Future<void> _pdf({required bool onizle}) => _calistir(() async {
        final b = await teklifPdf(
          kalemler: u.kalemler,
          ayarlar: u.ayarlar,
          musteriAdi: u.musteriAdi.isEmpty ? 'Sayın Müşterimiz' : u.musteriAdi,
          projeTuru: u.proje.ad,
          cizimler: {...u.cizimler, ...await teklifCizimleri(u.kalemler)},
          ekler: u.ekler,
        );
        if (!mounted) return;
        final ad = 'teklif-${teklifNo(DateTime.now())}.pdf';
        await (onizle ? pdfGoster(context, b, ad) : pdfPaylas(b, ad, konum: paylasimKonumu(context)));
      });

  /// Yalnız kısa yazı; WhatsApp bağlantısı dosya taşıyamaz.
  Future<void> _wa() => _calistir(() => whatsappAc(
        whatsappMetni(
          kalemler: u.kalemler,
          ayarlar: u.ayarlar,
          musteriAdi: u.musteriAdi.isEmpty ? 'Sayın Müşterimiz' : u.musteriAdi,
          projeTuru: u.proje.ad,
          ekler: u.ekler,
        ),
        telefon: u.musteriTelefon,
      ));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: u,
      builder: (context, _) {
        final s = u.sonuc;
        final pb = u.ayarlar.paraBirimi;
        return Scaffold(
          appBar: AppBar(title: Text(u.aktifNo == null ? 'Teklif' : 'Teklif ${u.aktifNo}'), actions: [
            IconButton(
              key: const Key('teklif_kaydet'),
              tooltip: 'Arşive kaydet (fiyatlar sabitlenir)',
              icon: const Icon(Icons.save_outlined),
              onPressed: u.kalemler.isEmpty
                  ? null
                  : () async {
                      final m = ScaffoldMessenger.of(context);
                      final k = await u.teklifKaydet();
                      m.showSnackBar(SnackBar(content: Text('${k.etiket} arşive kaydedildi')));
                    },
            ),
            IconButton(
              key: const Key('wa_mesaj'),
              tooltip: 'WhatsApp kısa mesaj (PDF\'siz)',
              icon: const Icon(Icons.chat_outlined),
              onPressed: _mesgul || u.kalemler.isEmpty ? null : _wa,
            ),
            IconButton(
              tooltip: 'Yeni teklif',
              icon: const Icon(Icons.note_add_outlined),
              onPressed: () {
                u.yeniTeklif();
                Navigator.pop(context);
              },
            ),
          ]),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            children: [
              Row(children: [
                Expanded(
                  child: TextField(
                    key: const Key('musteri'),
                    controller: _musteri,
                    decoration: const InputDecoration(labelText: 'Müşteri adı'),
                    onChanged: (v) => u.musteri(ad: v.trim()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _tel,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'WhatsApp no'),
                    onChanged: (v) => u.musteri(telefon: v.trim()),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              if (u.proje.id == 'insaat') ...[
                TextFormField(
                  key: const Key('daire'),
                  initialValue: '${u.daireSayisi}',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Daire sayısı',
                    helperText: 'Aşağıdaki pozlar bir daireyi temsil eder.',
                  ),
                  onChanged: (v) => u.daireAyarla(int.tryParse(v) ?? 1),
                ),
                const SizedBox(height: 12),
                if (u.kalemler.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Karşılaştırma (${u.daireSayisi} daire, KDV dahil)',
                            style: const TextStyle(color: mavi, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        for (final r in karsilastir(u.kalemler, u.ayarlar, u.daireSayisi))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(r.senaryo.ad),
                                  Text('Daire başı: ${paraYaz(r.daireBasi, pb)}', style: const TextStyle(color: soluk, fontSize: 12)),
                                ]),
                              ),
                              Text(paraYaz(r.toplam, pb), key: Key('senaryo_${r.senaryo.ad}'),
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                            ]),
                          ),
                      ]),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
              for (var i = 0; i < u.kalemler.length; i++)
                Card(
                  child: ExpansionTile(
                    title: Text('${u.kalemler[i].etiket} · ${u.kalemler[i].urun.ad}'),
                    subtitle: Text(
                      '${u.kalemler[i].enMm}×${u.kalemler[i].boyMm} mm · ${u.kalemler[i].adet} adet\n${u.kalemler[i].ozet}',
                      style: const TextStyle(color: soluk, fontSize: 12),
                    ),
                    trailing: Text(paraYaz(s.kalemler[i].netKurus, pb)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    children: [
                      for (final r in s.kalemler[i].satirlar)
                        Row(children: [Expanded(child: Text(r.ad, style: const TextStyle(color: soluk))), Text(paraYaz(r.kurus, pb))]),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => KalemEkrani(u: u, urun: u.kalemler[i].urun, mevcut: u.kalemler[i]),
                          )),
                          child: const Text('Düzenle'),
                        ),
                        TextButton(onPressed: () => u.kalemSil(u.kalemler[i].id), child: const Text('Sil')),
                      ]),
                    ],
                  ),
                ),
              if (u.kalemler.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('İskonto ve ek maliyet (KDV hariç)', style: TextStyle(color: mavi, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            key: const Key('iskonto_pct'),
                            controller: _iskPct,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'İskonto %',
                              errorText: yuzdeOku(_iskPct.text) == null ? '0–100 arası' : null,
                            ),
                            onChanged: (_) => _eklerGuncelle(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            key: const Key('iskonto_tutar'),
                            controller: _iskTutar,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'İskonto tutarı',
                              errorText: (tutarOku(_iskTutar.text) ?? -1) < 0 ? 'Geçersiz tutar' : null,
                            ),
                            onChanged: (_) => _eklerGuncelle(),
                          ),
                        ),
                      ]),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            key: const Key('ek_tutar'),
                            controller: _ekTutar,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            decoration: InputDecoration(
                              labelText: 'Ek maliyet',
                              errorText: tutarOku(_ekTutar.text) == null ? 'Geçersiz tutar' : null,
                            ),
                            onChanged: (_) => _eklerGuncelle(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _ekAciklama,
                            decoration: const InputDecoration(labelText: 'Açıklama'),
                            onChanged: (_) => _eklerGuncelle(),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ),
              if (u.kalemler.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(children: [
                      if (s.iskonto > 0) ...[
                        _satir('Kalemler toplamı', paraYaz(s.kalemToplami, pb)),
                        _satir('İskonto', '-${paraYaz(s.iskonto, pb)}', key: const Key('iskonto')),
                      ],
                      if (s.ekMaliyet != 0)
                        _satir(u.ekler.ekMaliyetAciklama.isEmpty ? 'Ek maliyet' : u.ekler.ekMaliyetAciklama, paraYaz(s.ekMaliyet, pb)),
                      _satir('Nakliye', paraYaz(s.nakliye, pb)),
                      _satir('KDV\'siz toplam', paraYaz(s.araToplam, pb)),
                      _satir('KDV (%${u.ayarlar.kdvPct.toStringAsFixed(0)})', paraYaz(s.kdv, pb)),
                      const Divider(),
                      _satir('KDV dahil toplam', paraYaz(s.toplam, pb), kalin: true, key: const Key('genel_toplam')),
                    ]),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('pdf_onizle'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: _mesgul || u.kalemler.isEmpty ? null : () => _pdf(onizle: true),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Önizle'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PdfGonderDugmesi(
                    key: const Key('pdf_gonder'),
                    basildi: _mesgul || u.kalemler.isEmpty ? null : () => _pdf(onizle: false),
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _satir(String a, String b, {bool kalin = false, Key? key}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(a, style: TextStyle(fontWeight: kalin ? FontWeight.w700 : null))),
          Text(b, key: key, style: TextStyle(fontWeight: kalin ? FontWeight.w700 : null, color: kalin ? mavi : null)),
        ]),
      );
}
