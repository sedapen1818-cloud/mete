import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:share_plus/share_plus.dart';
import 'package:xml/xml.dart';

import '../domain/fiyat_tablosu.dart';

const _enFazlaDosya = 5 * 1024 * 1024;
const _enFazlaAcilmis = 30 * 1024 * 1024;
const _enFazlaSutun = 50;
const _enFazlaSatirNo = 10000;

/// Kullanıcıya gösterilecek okuma hatası.
class ExcelHatasi implements Exception {
  const ExcelHatasi(this.mesaj);
  final String mesaj;
  @override
  String toString() => mesaj;
}

/// Dosya seçtirir ve içeriğini döndürür; vazgeçilirse null.
Future<Uint8List?> fiyatDosyasiSec() async {
  final f = await openFile(acceptedTypeGroups: const [
    XTypeGroup(
      label: 'Excel veya CSV',
      extensions: ['xlsx', 'csv'],
      mimeTypes: [
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        'application/vnd.ms-excel',
        'text/csv',
        'text/comma-separated-values',
      ],
      uniformTypeIdentifiers: ['org.openxmlformats.spreadsheetml.sheet', 'public.comma-separated-values-text'],
    ),
  ]);
  if (f == null) return null;
  if (await f.length() > _enFazlaDosya) throw const ExcelHatasi('Dosya 5 MB sınırından büyük.');
  return f.readAsBytes();
}

/// Güncel listeyi Excel dosyası olarak paylaşır / indirir.
Future<void> fiyatDosyasiPaylas(List<List<String>> tablo) async {
  const ad = 'aluvizyon-fiyat-listesi.xlsx';
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(xlsxYaz(tablo), name: ad, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
    fileNameOverrides: const [ad],
  ));
}

/// Seçilen dosyayı (xlsx ya da csv) satırlara ayırır.
List<List<String>> dosyaOku(Uint8List b) {
  if (b.length > _enFazlaDosya) throw const ExcelHatasi('Dosya 5 MB sınırından büyük.');
  if (b.length > 3 && b[0] == 0xD0 && b[1] == 0xCF) {
    throw const ExcelHatasi('Bu eski ya da şifreli bir Excel dosyası. Excel\'de "Farklı kaydet" ile şifresiz .xlsx olarak kaydedin.');
  }
  if (b.length > 3 && b[0] == 0x50 && b[1] == 0x4B) return xlsxOku(b);
  if (b.contains(0)) throw const ExcelHatasi('Bu dosya Excel ya da CSV değil.');
  try {
    return metniAyir(utf8.decode(b));
  } on FormatException {
    // Türkçe Windows'ta kaydedilen CSV (windows-1254).
    const harf = {'ð': 'ğ', 'Ð': 'Ğ', 'ý': 'ı', 'Ý': 'İ', 'þ': 'ş', 'Þ': 'Ş'};
    return metniAyir(latin1.decode(b).split('').map((c) => harf[c] ?? c).join());
  }
}

/// Excel dosyasının ilk sayfasını okur. Formüllerin son hesaplanan değeri alınır.
List<List<String>> xlsxOku(Uint8List b) {
  try {
    return _xlsxOku(b);
  } on ExcelHatasi {
    rethrow;
  } catch (_) {
    throw const ExcelHatasi('Excel dosyası okunamadı. Dosya bozuk olabilir.');
  }
}

List<List<String>> _xlsxOku(Uint8List b) {
  final zip = ZipDecoder().decodeBytes(b);
  if (zip.files.fold<int>(0, (t, f) => t + f.size) > _enFazlaAcilmis) throw const ExcelHatasi('Excel dosyası çok büyük.');
  XmlDocument? oku(String ad) {
    final v = zip.findFile(ad)?.readBytes();
    return v == null ? null : XmlDocument.parse(utf8.decode(v));
  }

  Iterable<XmlElement> hepsi(XmlNode n, String ad) => n.descendantElements.where((e) => e.localName == ad);
  Iterable<XmlElement> alt(XmlElement n, String ad) => n.childElements.where((e) => e.localName == ad);
  String? oz(XmlElement e, String ad) => e.attributes.where((a) => a.localName == ad).firstOrNull?.value;

  final kitap = oku('xl/workbook.xml');
  final ilk = kitap == null ? null : hepsi(kitap, 'sheet').firstOrNull;
  if (ilk == null) throw const ExcelHatasi('Bu dosyada Excel sayfası bulunamadı.');
  final rid = ilk.attributes.where((a) => a.localName == 'id').firstOrNull?.value;
  final iliski = oku('xl/_rels/workbook.xml.rels');
  final hedef = iliski == null ? null : hepsi(iliski, 'Relationship').where((e) => oz(e, 'Id') == rid).map((e) => oz(e, 'Target')).firstOrNull;
  final yol = hedef == null ? 'xl/worksheets/sheet1.xml' : hedef.startsWith('/') ? hedef.substring(1) : 'xl/$hedef';
  final sayfa = oku(yol);
  if (sayfa == null) throw const ExcelHatasi('Bu dosyada Excel sayfası bulunamadı.');

  // Zengin metin parçaları birleştirilir; okunuş (rPh) metni alınmaz.
  String metin(XmlElement e) => [
        for (final c in e.childElements)
          if (c.localName == 't') c.innerText else if (c.localName == 'r') for (final t in alt(c, 't')) t.innerText,
      ].join();
  final ortakXml = oku('xl/sharedStrings.xml');
  final ortak = [if (ortakXml != null) for (final si in hepsi(ortakXml, 'si')) metin(si)];

  final satirlar = <List<String>>[];
  var no = 0;
  for (final r in hepsi(sayfa, 'row')) {
    no = int.tryParse(oz(r, 'r') ?? '') ?? no + 1;
    final hucreler = <String>[];
    var sutun = -1;
    for (final c in alt(r, 'c')) {
      sutun = _sutunNo(oz(c, 'r')) ?? sutun + 1;
      if (sutun >= _enFazlaSutun) break;
      final v = alt(c, 'v').firstOrNull?.innerText ?? '';
      final deger = switch (oz(c, 't')) {
        's' => ortak[int.parse(v)],
        'inlineStr' => [for (final i in alt(c, 'is')) metin(i)].join(),
        'str' || 'b' || 'e' || 'd' => v,
        _ => _sayiMetni(v),
      };
      while (hucreler.length <= sutun) {
        hucreler.add('');
      }
      hucreler[sutun] = deger.trim();
    }
    if (hucreler.every((h) => h.isEmpty)) continue;
    if (no > _enFazlaSatirNo) throw const ExcelHatasi('Excel sayfasında çok fazla satır var.');
    // Boş satırlar korunur: hata mesajındaki satır numarası Excel ile aynı olsun.
    while (satirlar.length < no) {
      satirlar.add(const []);
    }
    satirlar[no - 1] = hucreler;
  }
  return satirlar;
}

/// "C12" → 2.
int? _sutunNo(String? ref) {
  final harf = ref == null ? null : RegExp(r'^[A-Z]{1,3}').stringMatch(ref);
  return harf == null ? null : harf.codeUnits.fold<int>(0, (n, c) => n * 26 + c - 64) - 1;
}

/// Excel sayısını Türkçe yazar: 250.30000000000001 → "250,3".
String _sayiMetni(String v) {
  final d = double.tryParse(v);
  if (d == null || !d.isFinite) return v;
  return d.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', ',');
}

/// Tabloyu tek sayfalık Excel dosyasına yazar; Fiyat ve Kg/m sayı hücresidir.
Uint8List xlsxYaz(List<List<String>> tablo) {
  const ns = 'http://schemas.openxmlformats.org';
  const bas = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  final sb = StringBuffer('$bas<worksheet xmlns="$ns/spreadsheetml/2006/main">'
      '<cols><col min="1" max="1" width="18" customWidth="1"/><col min="2" max="2" width="46" customWidth="1"/>'
      '<col min="3" max="5" width="12" customWidth="1"/></cols><sheetData>');
  for (final (i, r) in tablo.indexed) {
    sb.write('<row r="${i + 1}">');
    for (final (j, h) in r.indexed) {
      if (h.isEmpty) continue;
      final ref = '${String.fromCharCode(65 + j)}${i + 1}';
      if (i > 0 && j >= 3) {
        sb.write('<c r="$ref"><v>${h.replaceAll(',', '.')}</v></c>');
      } else {
        sb.write('<c r="$ref" t="inlineStr"${i == 0 ? ' s="1"' : ''}><is><t xml:space="preserve">${XmlText(h).toXmlString()}</t></is></c>');
      }
    }
    sb.write('</row>');
  }
  sb.write('</sheetData></worksheet>');
  final dosyalar = {
    '[Content_Types].xml': '$bas<Types xmlns="$ns/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>',
    '_rels/.rels': '$bas<Relationships xmlns="$ns/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$ns/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml': '$bas<workbook xmlns="$ns/spreadsheetml/2006/main" xmlns:r="$ns/officeDocument/2006/relationships">'
        '<sheets><sheet name="Fiyatlar" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels': '$bas<Relationships xmlns="$ns/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$ns/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="$ns/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>',
    'xl/styles.xml': '$bas<styleSheet xmlns="$ns/spreadsheetml/2006/main">'
        '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
        '<borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs>'
        '<cellXfs count="2"><xf fontId="0"/><xf fontId="1" applyFont="1"/></cellXfs></styleSheet>',
    'xl/worksheets/sheet1.xml': sb.toString(),
  };
  final zip = Archive();
  dosyalar.forEach((ad, icerik) => zip.addFile(ArchiveFile.bytes(ad, utf8.encode(icerik))));
  return ZipEncoder().encodeBytes(zip);
}
