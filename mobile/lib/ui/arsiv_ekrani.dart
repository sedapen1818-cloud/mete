import 'package:flutter/material.dart';

import '../data/teklif_pdf.dart';
import '../domain/hesap.dart';
import '../domain/teklif_kaydi.dart';
import '../state/uygulama.dart';
import 'pdf_ekrani.dart';
import 'tema.dart';
import 'teklif_ekrani.dart';
import 'urun_cizimi.dart';

/// Kaydedilmiş teklifler. Tutarlar kayıt anındaki fiyatlarla sabittir.
class ArsivEkrani extends StatelessWidget {
  const ArsivEkrani({super.key, required this.u});
  final Uygulama u;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: u,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Teklif arşivi')),
        body: u.arsiv.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Henüz kayıtlı teklif yok. Teklif ekranında "Kaydet" ile arşive eklenir.',
                      textAlign: TextAlign.center, style: TextStyle(color: soluk)),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final k in u.arsiv)
                    Card(
                      child: ListTile(
                        key: Key('arsiv_${k.etiket}'),
                        title: Text('${k.etiket} · ${k.musteriAdi.isEmpty ? 'Müşteri yok' : k.musteriAdi}'),
                        subtitle: Text('${tarihYaz(k.tarih)} · ${k.projeAd} · fiyat sürümü ${k.fiyatSurumu}',
                            style: const TextStyle(color: soluk, fontSize: 12)),
                        trailing: Text(paraYaz(k.toplam, k.pb), style: const TextStyle(fontWeight: FontWeight.w700)),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => KayitEkrani(u: u, k: k))),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Tek kaydın değişmez görünümü.
class KayitEkrani extends StatefulWidget {
  const KayitEkrani({super.key, required this.u, required this.k});
  final Uygulama u;
  final TeklifKaydi k;

  @override
  State<KayitEkrani> createState() => _KayitEkraniState();
}

class _KayitEkraniState extends State<KayitEkrani> {
  bool _mesgul = false;
  TeklifKaydi get k => widget.k;

  Future<void> _pdf() async {
    setState(() => _mesgul = true);
    try {
      final b = await teklifPdf(
        kalemler: k.kalemler,
        ayarlar: k.ayarlar,
        ekler: k.ekler,
        musteriAdi: k.musteriAdi.isEmpty ? 'Sayın Müşterimiz' : k.musteriAdi,
        projeTuru: k.projeAd,
        tarih: k.tarih,
        no: k.etiket,
        cizimler: await teklifCizimleri(k.kalemler),
      );
      if (mounted) await pdfGoster(context, b, 'teklif-${k.etiket.replaceAll(' ', '-')}.pdf');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('İşlem yapılamadı: $e')));
    } finally {
      if (mounted) setState(() => _mesgul = false);
    }
  }

  Widget _satir(String a, int kurus, {bool kalin = false, bool eksi = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(a, style: TextStyle(fontWeight: kalin ? FontWeight.w700 : null))),
          Text('${eksi ? '-' : ''}${paraYaz(kurus, k.pb)}',
              style: TextStyle(fontWeight: kalin ? FontWeight.w700 : null, color: kalin ? mavi : null)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(k.etiket)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
        children: [
          Text('${k.musteriAdi.isEmpty ? 'Müşteri yok' : k.musteriAdi} · ${k.projeAd} · ${tarihYaz(k.tarih)}',
              style: const TextStyle(color: soluk)),
          const SizedBox(height: 4),
          Text('Kayıt anındaki fiyatlarla sabittir (fiyat sürümü ${k.fiyatSurumu}, hesap kuralı ${k.kuralSurumu}).',
              style: const TextStyle(color: soluk, fontSize: 12)),
          const SizedBox(height: 8),
          for (final s in k.satirlar)
            Card(
              child: ExpansionTile(
                title: Text(s.baslik),
                subtitle: Text(s.olcu, style: const TextStyle(color: soluk, fontSize: 12)),
                trailing: Text(paraYaz(s.netKurus, k.pb)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [for (final d in s.dokum) _satir(d.$1, d.$2)],
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                if (k.iskonto > 0) ...[
                  _satir('Kalemler toplamı', k.kalemToplami),
                  _satir('İskonto', k.iskonto, eksi: true),
                ],
                if (k.ekMaliyet != 0)
                  _satir(k.ekler.ekMaliyetAciklama.isEmpty ? 'Ek maliyet' : k.ekler.ekMaliyetAciklama, k.ekMaliyet),
                _satir('Nakliye', k.nakliye),
                _satir('KDV\'siz toplam', k.araToplam),
                _satir('KDV', k.kdv),
                const Divider(),
                _satir('KDV dahil toplam', k.toplam, kalin: true),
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
                onPressed: _mesgul ? null : _pdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('PDF'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                key: const Key('revizyon_ac'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () {
                  widget.u.revizyonAc(k);
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TeklifEkrani(u: widget.u)));
                },
                icon: const Icon(Icons.edit_note),
                label: const Text('Revizyon aç'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
