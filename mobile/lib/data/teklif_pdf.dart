import 'dart:math' show min;

import 'package:flutter/services.dart' show Uint8List, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/ayarlar.dart';
import '../domain/hesap.dart';
import '../domain/katalog.dart';

const _lacivert = PdfColor.fromInt(0xFF0A1A33);
const _mavi = PdfColor.fromInt(0xFF38BDF8);
const _gri = PdfColor.fromInt(0xFF64748B);
const _acik = PdfColor.fromInt(0xFFF1F5F9);

String _iki(int n) => n.toString().padLeft(2, '0');
String tarihYaz(DateTime t) => '${_iki(t.day)}.${_iki(t.month)}.${t.year}';
String teklifNo(DateTime t) =>
    'T-${t.year}${_iki(t.month)}${_iki(t.day)}-${_iki(t.hour)}${_iki(t.minute)}';

String _yuzde(double x) => x == x.roundToDouble() ? x.toInt().toString() : x.toString();

/// 'Ad: değer' satırlarını ayırır; iki noktasız satır başlıksız yazılır.
List<(String, String)> malzemeSatirlari(String metin) => [
      for (final s in metin.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty))
        if (s.indexOf(':') case final i when i > 0 && i < s.length - 1) (s.substring(0, i).trim(), s.substring(i + 1).trim()) else ('', s),
    ];

/// A4 teklif PDF'i üretir. [cizimler]: 'id' ölçülü çizim, 'id_3d' görünüm,
/// 'id_foto' fotoğraflı görünüm (PNG). [font]/[fontBold] verilmezse assets'ten Noto Sans yüklenir.
Future<Uint8List> teklifPdf({
  required List<Kalem> kalemler,
  required FiyatAyarlari ayarlar,
  required String musteriAdi,
  required String projeTuru,
  DateTime? tarih,
  String? no,
  pw.Font? font,
  pw.Font? fontBold,
  Map<String, Uint8List> cizimler = const {},
  TeklifEkleri ekler = const TeklifEkleri(),
}) async {
  final t = tarih ?? DateTime.now();
  final belgeNo = no ?? teklifNo(t);
  final normal = font ?? pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
  final kalin = fontBold ??
      (font ?? pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Bold.ttf')));
  final sonuc = teklifHesapla(kalemler, ayarlar, ekler);
  final pb = ayarlar.paraBirimi;
  String para(int k) => paraYaz(k, pb);

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: normal, bold: kalin),
    title: 'Teklif $belgeNo',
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

  pw.Widget baslik(String t) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 18, bottom: 8),
        padding: const pw.EdgeInsets.only(bottom: 4),
        decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _mavi, width: 1.5))),
        child: pw.Row(children: [pw.Text(t, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _lacivert))]),
      );

  pw.Widget detaySatiri(String ad, String deger, {double genislik = 95}) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.6),
        decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _acik))),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          if (ad.isNotEmpty) pw.SizedBox(width: genislik, child: pw.Text(ad, style: const pw.TextStyle(fontSize: 8, color: _gri))),
          pw.Expanded(child: pw.Text(deger, style: const pw.TextStyle(fontSize: 8.5, color: _lacivert))),
        ]),
      );

  pw.Widget kart(Kalem k, pw.Widget icerik) => pw.Container(
        decoration: pw.BoxDecoration(border: pw.Border.all(color: _acik, width: 1.2)),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
          pw.Container(
            color: _acik,
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: pw.Text('${k.etiket} · ${k.urun.ad}', maxLines: 1, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _lacivert)),
          ),
          icerik,
        ]),
      );

  /// Ölçülü çizimler teklif sırasıyla, yan yana ikişer.
  pw.Widget cizimSatiri(int i) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          for (final (n, k) in [kalemler[i], if (i + 1 < kalemler.length) kalemler[i + 1]].indexed) ...[
            if (n > 0) pw.SizedBox(width: 10),
            pw.SizedBox(
              width: 256,
              child: kart(
                k,
                pw.Container(
                  height: 182,
                  alignment: pw.Alignment.center,
                  padding: const pw.EdgeInsets.all(3),
                  child: cizimler[k.id] == null ? null : pw.Image(pw.MemoryImage(cizimler[k.id]!), fit: pw.BoxFit.contain),
                ),
              ),
            ),
          ],
        ]),
      );

  /// Görünüm ve detay. Kart sayfa ortasında bölünmez.
  pw.Widget detayKarti(Kalem k) {
    final uc = cizimler['${k.id}_3d'], foto = cizimler['${k.id}_foto'];
    pw.Widget altBaslik(String t) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Text(t, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _gri)),
        );
    return pw.Inseparable(
      child: pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: kart(
          k,
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(8, 5, 8, 8),
            child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              if (uc != null || foto != null)
                pw.Container(
                  width: 200,
                  margin: const pw.EdgeInsets.only(right: 12),
                  child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    if (uc != null) ...[altBaslik('Görünüm'), pw.Image(pw.MemoryImage(uc), height: 118, fit: pw.BoxFit.contain)],
                    if (foto != null) ...[altBaslik('Yerinde görünüm'), pw.Image(pw.MemoryImage(foto), height: 118, fit: pw.BoxFit.contain)],
                  ]),
                ),
              pw.Expanded(
                child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
                  altBaslik('Detay'),
                  for (final (ad, deger) in k.detaylar) detaySatiri(ad, deger),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // Her parça ayrı verilir ki çok pozlu teklif sayfalara bölünebilsin.
  final malzeme = malzemeSatirlari(ayarlar.malzemeBilgisi);
  final govde = <pw.Widget>[
          pw.SizedBox(height: 20),
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                bilgi('Müşteri', musteriAdi.trim().isEmpty ? '-' : musteriAdi),
                bilgi('Proje türü', projeTuru),
              ]),
            ),
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                bilgi('Teklif no', belgeNo),
                bilgi('Tarih', tarihYaz(t)),
                bilgi('Geçerlilik',
                    '${ayarlar.teklifGecerlilikGun} gün (${tarihYaz(t.add(Duration(days: ayarlar.teklifGecerlilikGun)))})'),
              ]),
            ),
          ]),
          pw.Container(height: 2, color: _mavi, margin: const pw.EdgeInsets.symmetric(vertical: 12)),
          // Başlıklar ilk kartla aynı sayfada kalır.
          if (kalemler.any((k) => cizimler.containsKey(k.id))) ...[
            pw.Inseparable(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [baslik('Çizimler'), cizimSatiri(0)])),
            for (var i = 2; i < kalemler.length; i += 2) cizimSatiri(i),
          ],
          if (kalemler.isNotEmpty) ...[
            pw.Inseparable(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [baslik('Detaylar'), detayKarti(kalemler.first)])),
            for (final k in kalemler.skip(1)) detayKarti(k),
          ],
          // Fiyat tablosu ve toplam, bir sayfaya sığıyorsa bölünmez.
          pw.NewPage(freeSpace: min(650, 200 + 24.0 * kalemler.length)),
          baslik('Fiyat'),
          pw.TableHelper.fromTextArray(
            headers: ['Poz', 'Ürün', 'Ölçü (mm)', 'Adet', 'Tutar (KDV\'siz)'],
            data: [
              for (var i = 0; i < kalemler.length; i++)
                [
                  kalemler[i].etiket,
                  kalemler[i].urun.ad,
                  kalemler[i].urun.olcuTipi == OlcuTipi.dogrusal ? '${kalemler[i].enMm}' : '${kalemler[i].enMm} × ${kalemler[i].boyMm}',
                  '${kalemler[i].adet}',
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
              0: const pw.FlexColumnWidth(),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FixedColumnWidth(72),
              3: const pw.FixedColumnWidth(32),
              4: const pw.FixedColumnWidth(110),
            },
            cellAlignments: {
              2: pw.Alignment.center,
              3: pw.Alignment.center,
              4: pw.Alignment.centerRight,
            },
            headerAlignments: {
              2: pw.Alignment.center,
              3: pw.Alignment.center,
              4: pw.Alignment.centerRight,
            },
          ),
          pw.SizedBox(height: 14),
          pw.Inseparable(child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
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
                toplamSatir('KDV\'siz toplam (nakliye dahil)', para(sonuc.araToplam)),
                toplamSatir('KDV (%${_yuzde(ayarlar.kdvPct)})', para(sonuc.kdv)),
                pw.SizedBox(height: 4),
                toplamSatir('KDV DAHİL TOPLAM', para(sonuc.toplam), vurgu: true),
              ]),
            ),
          ])),
          if (malzeme.isNotEmpty) ...[
            baslik('Malzeme kalitesi ve teknik değerler'),
            for (final (ad, deger) in malzeme) detaySatiri(ad, deger, genislik: 180),
          ],
  ];

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    maxPages: 500,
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
                  pw.Text(belgeNo, style: const pw.TextStyle(fontSize: 9, color: PdfColors.white)),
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
      for (final w in govde) w is pw.NewPage ? w : pw.Padding(padding: const pw.EdgeInsets.symmetric(horizontal: 36), child: w),
    ],
  ));
  return doc.save();
}
