import 'package:flutter/services.dart' show Uint8List, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/ayarlar.dart';
import '../domain/hesap.dart';

const _lacivert = PdfColor.fromInt(0xFF0A1A33);
const _mavi = PdfColor.fromInt(0xFF38BDF8);
const _gri = PdfColor.fromInt(0xFF64748B);
const _acik = PdfColor.fromInt(0xFFF1F5F9);

String _iki(int n) => n.toString().padLeft(2, '0');
String tarihYaz(DateTime t) => '${_iki(t.day)}.${_iki(t.month)}.${t.year}';
String teklifNo(DateTime t) =>
    'T-${t.year}${_iki(t.month)}${_iki(t.day)}-${_iki(t.hour)}${_iki(t.minute)}';

String _yuzde(double x) => x == x.roundToDouble() ? x.toInt().toString() : x.toString();

/// A4 teklif PDF'i üretir. [font]/[fontBold] verilmezse assets'ten Noto Sans yüklenir.
Future<Uint8List> teklifPdf({
  required List<Kalem> kalemler,
  required FiyatAyarlari ayarlar,
  required String musteriAdi,
  required String projeTuru,
  DateTime? tarih,
  pw.Font? font,
  pw.Font? fontBold,
  Map<String, Uint8List> cizimler = const {},
  TeklifEkleri ekler = const TeklifEkleri(),
}) async {
  final t = tarih ?? DateTime.now();
  final normal = font ?? pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
  final kalin = fontBold ??
      (font ?? pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Bold.ttf')));
  final sonuc = teklifHesapla(kalemler, ayarlar, ekler);
  final pb = ayarlar.paraBirimi;
  String para(int k) => paraYaz(k, pb);

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: normal, bold: kalin),
    title: 'Teklif ${teklifNo(t)}',
    author: ayarlar.firmaAdi,
  );

  pw.Widget bilgi(String etiket, String deger) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: pw.Row(children: [
          pw.SizedBox(
              width: 70, child: pw.Text(etiket, style: const pw.TextStyle(fontSize: 9, color: _gri))),
          pw.Text(deger, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
        ]),
      );

  pw.Widget toplamSatir(String etiket, String deger, {bool vurgu = false}) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        color: vurgu ? _lacivert : null,
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text(etiket,
              style: pw.TextStyle(
                  fontSize: vurgu ? 12 : 10,
                  color: vurgu ? PdfColors.white : _lacivert,
                  fontWeight: vurgu ? pw.FontWeight.bold : null)),
          pw.Text(deger,
              style: pw.TextStyle(
                  fontSize: vurgu ? 12 : 10,
                  color: vurgu ? _mavi : _lacivert,
                  fontWeight: pw.FontWeight.bold)),
        ]),
      );

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(0, 0, 0, 28),
    header: (ctx) => ctx.pageNumber == 1
        ? pw.Container(
            color: _lacivert,
            padding: const pw.EdgeInsets.fromLTRB(36, 28, 36, 22),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text(ayarlar.firmaAdi,
                      style: pw.TextStyle(
                          fontSize: 18, color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
                  if (ayarlar.firmaTelefon.trim().isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 4),
                      child: pw.Text('Tel: ${ayarlar.firmaTelefon}',
                          style: const pw.TextStyle(fontSize: 10, color: _mavi)),
                    ),
                ]),
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                  pw.Text('TEKLİF',
                      style: pw.TextStyle(
                          fontSize: 24,
                          color: _mavi,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 2)),
                  pw.Text(teklifNo(t), style: const pw.TextStyle(fontSize: 9, color: PdfColors.white)),
                ]),
              ],
            ),
          )
        : pw.SizedBox(height: 28),
    footer: (ctx) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 36),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(ayarlar.firmaAdi, style: const pw.TextStyle(fontSize: 8, color: _gri)),
        pw.Text('Sayfa ${ctx.pageNumber}/${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _gri)),
      ]),
    ),
    build: (ctx) => [
      pw.Padding(
        padding: const pw.EdgeInsets.fromLTRB(36, 20, 36, 0),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                bilgi('Müşteri', musteriAdi.trim().isEmpty ? '-' : musteriAdi),
                bilgi('Proje türü', projeTuru),
              ]),
            ),
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                bilgi('Teklif no', teklifNo(t)),
                bilgi('Tarih', tarihYaz(t)),
                bilgi('Geçerlilik',
                    '${ayarlar.teklifGecerlilikGun} gün (${tarihYaz(t.add(Duration(days: ayarlar.teklifGecerlilikGun)))})'),
              ]),
            ),
          ]),
          pw.Container(height: 2, color: _mavi, margin: const pw.EdgeInsets.symmetric(vertical: 12)),
          pw.TableHelper.fromTextArray(
            headers: ['Poz', 'Ürün', 'Ölçü (mm)', 'Adet', 'Seçenekler', 'Tutar'],
            data: [
              for (var i = 0; i < kalemler.length; i++)
                [
                  kalemler[i].etiket,
                  kalemler[i].urun.ad,
                  '${kalemler[i].enMm} × ${kalemler[i].boyMm}',
                  '${kalemler[i].adet}',
                  kalemler[i].ozet,
                  para(sonuc.kalemler[i].netKurus),
                ],
            ],
            border: null,
            headerDecoration: const pw.BoxDecoration(color: _lacivert),
            headerStyle:
                pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 9),
            oddRowDecoration: const pw.BoxDecoration(color: _acik),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            columnWidths: {
              0: const pw.FixedColumnWidth(40),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FixedColumnWidth(72),
              3: const pw.FixedColumnWidth(32),
              4: const pw.FlexColumnWidth(3),
              5: const pw.FixedColumnWidth(80),
            },
            cellAlignments: {
              2: pw.Alignment.center,
              3: pw.Alignment.center,
              5: pw.Alignment.centerRight,
            },
            headerAlignments: {
              2: pw.Alignment.center,
              3: pw.Alignment.center,
              5: pw.Alignment.centerRight,
            },
          ),
          if (kalemler.any((k) => cizimler.containsKey(k.id) || cizimler.containsKey('${k.id}_foto'))) ...[
            pw.SizedBox(height: 12),
            pw.Text('Uygulanacak sistemler', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _lacivert)),
            pw.SizedBox(height: 6),
            pw.Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in kalemler)
                for (final anahtar in [k.id, '${k.id}_foto'])
                if (cizimler[anahtar] != null)
                  pw.Container(
                    width: 255,
                    padding: const pw.EdgeInsets.all(4),
                    decoration: pw.BoxDecoration(border: pw.Border.all(color: _acik, width: 1)),
                    child: pw.Column(children: [
                      pw.Image(pw.MemoryImage(cizimler[anahtar]!), height: anahtar.endsWith('_foto') ? 160 : 110, fit: pw.BoxFit.contain),
                      pw.Text('${anahtar.endsWith('_foto') ? 'Yerinde görünüm · ' : ''}${k.etiket} · ${k.urun.ad} · ${k.enMm} × ${k.boyMm} mm', style: const pw.TextStyle(fontSize: 8)),
                    ]),
                  ),
            ]),
          ],
          pw.SizedBox(height: 14),
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(right: 20, top: 4),
                child: pw.Text(
                  'Fiyatlara nakliye dahildir. Teklif ${ayarlar.teklifGecerlilikGun} gün geçerlidir.',
                  style: const pw.TextStyle(fontSize: 8, color: _gri),
                ),
              ),
            ),
            pw.SizedBox(
              width: 230,
              child: pw.Column(children: [
                if (sonuc.iskonto > 0) ...[
                  toplamSatir('Kalemler toplamı', para(sonuc.kalemToplami)),
                  toplamSatir('İskonto', '-${para(sonuc.iskonto)}'),
                ],
                if (sonuc.ekMaliyet != 0)
                  toplamSatir(ekler.ekMaliyetAciklama.trim().isEmpty ? 'Ek maliyet' : ekler.ekMaliyetAciklama.trim(), para(sonuc.ekMaliyet)),
                toplamSatir('Ara toplam (nakliye dahil)', para(sonuc.araToplam)),
                toplamSatir('KDV (%${_yuzde(ayarlar.kdvPct)})', para(sonuc.kdv)),
                pw.SizedBox(height: 4),
                toplamSatir('GENEL TOPLAM', para(sonuc.toplam), vurgu: true),
              ]),
            ),
          ]),
        ]),
      ),
    ],
  ));
  return doc.save();
}
