import 'dart:convert';
import 'dart:io';

import 'package:aluvizyon/data/paylas.dart';
import 'package:aluvizyon/data/teklif_pdf.dart';
import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

final ayar = FiyatAyarlari(firmaAdi: 'Şahin Alüminyum', firmaTelefon: '+90 (532) 111 22 33');
final kalemler = [
  Kalem(id: '1', urun: pencere, etiket: 'P1', enMm: 1500, boyMm: 1200, adet: 2, secimler: const {}),
  Kalem(id: '2', urun: pencere, etiket: 'P2', enMm: 900, boyMm: 1400, adet: 1, secimler: const {'Sistem': 1}),
];

pw.Font yukle(String ad) =>
    pw.Font.ttf(File('assets/fonts/$ad').readAsBytesSync().buffer.asByteData());

void main() {
  test('PDF üretilir ve %PDF ile başlar', () async {
    final b = await teklifPdf(
      kalemler: kalemler,
      ayarlar: ayar,
      musteriAdi: 'Ayşe Çığırgan İğdeli',
      projeTuru: 'Pencere & Kapı',
      tarih: DateTime(2026, 12, 5, 14, 30),
      font: yukle('NotoSans-Regular.ttf'),
      fontBold: yukle('NotoSans-Bold.ttf'),
    );
    expect(b.length, greaterThan(1000));
    expect(ascii.decode(b.sublist(0, 4)), '%PDF');
  });

  test('WhatsApp metni müşteri ve toplamı içerir', () {
    final m = whatsappMetni(
        kalemler: kalemler, ayarlar: ayar, musteriAdi: 'Ayşe Yılmaz', projeTuru: 'Pencere');
    final toplam = paraYaz(teklifHesapla(kalemler, ayar).toplam, ayar.paraBirimi);
    expect(m, contains('Ayşe Yılmaz'));
    expect(m, contains(toplam));
    expect(m, contains('Şahin Alüminyum'));
  });

  test('wa.me URL doğru encode edilir', () {
    final u = whatsappUri('Merhaba Ayşe & Co\nToplam: 1.000,00 TL', telefon: '+90 (532) 111-22-33');
    expect(u.host, 'wa.me');
    expect(u.path, '/905321112233');
    expect(u.queryParameters['text'], 'Merhaba Ayşe & Co\nToplam: 1.000,00 TL');
    expect(u.toString(), contains('%26'));
    expect(u.toString(), contains('%0A'));
    expect(whatsappUri('a b').toString(), 'https://wa.me/?text=a%20b');
  });
}
