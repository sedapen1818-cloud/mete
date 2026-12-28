import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../data/paylas.dart';

/// Paylaşım menüsünün iPad'de çıkacağı yer.
Rect? paylasimKonumu(BuildContext context) {
  final b = context.findRenderObject();
  return b is RenderBox && b.hasSize ? b.localToGlobal(Offset.zero) & b.size : null;
}

/// PDF'i önce gösterir. Web'de önizleme dış sunucudan kod yüklediği için
/// PDF doğrudan paylaşılır ya da indirilir.
Future<void> pdfGoster(BuildContext context, Uint8List pdf, String dosyaAdi) => kIsWeb
    ? pdfPaylas(pdf, dosyaAdi, konum: paylasimKonumu(context))
    : Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PdfEkrani(pdf: pdf, dosyaAdi: dosyaAdi)));

/// Teklif PDF'inin önizlemesi; gönderme ve yazdırma.
class PdfEkrani extends StatelessWidget {
  const PdfEkrani({super.key, required this.pdf, required this.dosyaAdi});
  final Uint8List pdf;
  final String dosyaAdi;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Teklif PDF'), actions: [
          IconButton(
            tooltip: 'Yazdır',
            icon: const Icon(Icons.print_outlined),
            onPressed: () => Printing.layoutPdf(onLayout: (_) => pdf, name: dosyaAdi),
          ),
        ]),
        body: PdfPreview(build: (_) => pdf, useActions: false),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: PdfGonderDugmesi(
              basildi: () async {
                final m = ScaffoldMessenger.of(context);
                try {
                  await pdfPaylas(pdf, dosyaAdi, konum: paylasimKonumu(context));
                } catch (e) {
                  m.showSnackBar(SnackBar(content: Text('PDF gönderilemedi: $e')));
                }
              },
            ),
          ),
        ),
      );
}

class PdfGonderDugmesi extends StatelessWidget {
  const PdfGonderDugmesi({super.key, required this.basildi});
  final VoidCallback? basildi;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: const Color(0xFF22C55E),
          foregroundColor: const Color(0xFF052E16),
        ),
        onPressed: basildi,
        icon: const Icon(Icons.send_outlined),
        label: const Text('PDF gönder'),
      );
}
