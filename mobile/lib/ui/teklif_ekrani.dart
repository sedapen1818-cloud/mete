import 'package:flutter/material.dart';

import '../data/paylas.dart';
import '../data/teklif_pdf.dart';
import '../domain/hesap.dart';
import '../domain/karsilastir.dart';
import '../state/uygulama.dart';
import 'kalem_ekrani.dart';
import 'tema.dart';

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
  bool _mesgul = false;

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

  Future<void> _pdf() => _calistir(() async {
        final b = await teklifPdf(
          kalemler: u.kalemler,
          ayarlar: u.ayarlar,
          musteriAdi: u.musteriAdi.isEmpty ? 'Sayın Müşterimiz' : u.musteriAdi,
          projeTuru: u.proje.ad,
          cizimler: u.cizimler,
        );
        await pdfPaylas(b, 'teklif-${teklifNo(DateTime.now())}.pdf');
      });

  Future<void> _wa() => _calistir(() => whatsappAc(
        whatsappMetni(
          kalemler: u.kalemler,
          ayarlar: u.ayarlar,
          musteriAdi: u.musteriAdi.isEmpty ? 'Sayın Müşterimiz' : u.musteriAdi,
          projeTuru: u.proje.ad,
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
          appBar: AppBar(title: const Text('Teklif'), actions: [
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
                    child: Column(children: [
                      _satir('Nakliye', paraYaz(u.ayarlar.nakliye, pb)),
                      _satir('Ara toplam', paraYaz(s.araToplam, pb)),
                      _satir('KDV (%${u.ayarlar.kdvPct.toStringAsFixed(0)})', paraYaz(s.kdv, pb)),
                      const Divider(),
                      _satir('Toplam', paraYaz(s.toplam, pb), kalin: true, key: const Key('genel_toplam')),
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
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: _mesgul || u.kalemler.isEmpty ? null : _pdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('PDF teklif'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: const Color(0xFF22C55E),
                      foregroundColor: const Color(0xFF052E16),
                    ),
                    onPressed: _mesgul || u.kalemler.isEmpty ? null : _wa,
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('WhatsApp'),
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
