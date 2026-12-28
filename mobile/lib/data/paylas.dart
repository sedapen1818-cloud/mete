import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/ayarlar.dart';
import '../domain/hesap.dart';

/// Kısa düz metin teklif özeti (WhatsApp için).
String whatsappMetni({
  required List<Kalem> kalemler,
  required FiyatAyarlari ayarlar,
  required String musteriAdi,
  required String projeTuru,
  TeklifEkleri ekler = const TeklifEkleri(),
}) {
  final s = teklifHesapla(kalemler, ayarlar, ekler);
  final pb = ayarlar.paraBirimi;
  final b = StringBuffer()
    ..writeln('*${ayarlar.firmaAdi}* - Teklif')
    ..writeln('Müşteri: $musteriAdi')
    ..writeln('Proje: $projeTuru')
    ..writeln();
  for (var i = 0; i < kalemler.length; i++) {
    final k = kalemler[i];
    b.writeln('• ${k.etiket} ${k.urun.ad} ${k.enMm}×${k.boyMm} mm ×${k.adet}: '
        '${paraYaz(s.kalemler[i].netKurus, pb)}');
  }
  b.writeln();
  if (s.iskonto > 0) b.writeln('İskonto: -${paraYaz(s.iskonto, pb)}');
  if (s.ekMaliyet != 0) {
    b.writeln('${ekler.ekMaliyetAciklama.trim().isEmpty ? 'Ek maliyet' : ekler.ekMaliyetAciklama.trim()}: ${paraYaz(s.ekMaliyet, pb)}');
  }
  b
    ..writeln('KDV\'siz toplam: ${paraYaz(s.araToplam, pb)}')
    ..writeln('KDV: ${paraYaz(s.kdv, pb)}')
    ..writeln('*KDV dahil toplam: ${paraYaz(s.toplam, pb)}*')
    ..write('Teklif ${ayarlar.teklifGecerlilikGun} gün geçerlidir.');
  if (ayarlar.firmaTelefon.trim().isNotEmpty) b.write('\nTel: ${ayarlar.firmaTelefon}');
  return b.toString();
}

/// wa.me bağlantısı; telefon yalnızca rakamlara indirgenir.
Uri whatsappUri(String metin, {String? telefon}) {
  final t = (telefon ?? '').replaceAll(RegExp(r'\D'), '');
  return Uri.parse('https://wa.me/$t?text=${Uri.encodeComponent(metin)}');
}

Future<void> whatsappAc(String metin, {String? telefon}) async {
  final uri = whatsappUri(metin, telefon: telefon);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw Exception('WhatsApp açılamadı');
  }
}

/// PDF dosyasını paylaşım menüsüne verir (WhatsApp, e-posta...). Alıcıyı kullanıcı
/// seçer. [konum] iPad'de menünün çıkacağı yerdir; orada zorunludur.
Future<void> pdfPaylas(Uint8List pdf, String dosyaAdi, {Rect? konum}) async {
  final ad = dosyaAdi.toLowerCase().endsWith('.pdf') ? dosyaAdi : '$dosyaAdi.pdf';
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(pdf, name: ad, mimeType: 'application/pdf')],
    fileNameOverrides: [ad],
    sharePositionOrigin: konum,
  ));
}
