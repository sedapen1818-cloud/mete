import 'dart:convert';
import 'dart:io';

import 'package:aluvizyon/data/teklif_pdf.dart';
import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:aluvizyon/state/uygulama.dart';
import 'package:aluvizyon/ui/teklif_ekrani.dart';
import 'package:aluvizyon/ui/urun_cizimi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';

pw.Font _font(String ad) => pw.Font.ttf(File('assets/fonts/$ad').readAsBytesSync().buffer.asByteData());

Kalem _poz(Urun u, int i, {Map<String, int> sec = const {}}) =>
    Kalem(id: '$i', urun: u, etiket: 'P$i', enMm: 1500, boyMm: 1200, adet: 1, secimler: sec, en2Mm: 1000, en3Mm: 900);

Future<Uint8List> _pdf(List<Kalem> k, {FiyatAyarlari? ayar}) async => teklifPdf(
      kalemler: k,
      ayarlar: ayar ?? FiyatAyarlari(),
      musteriAdi: 'Deneme',
      projeTuru: 'Ev',
      font: _font('NotoSans-Regular.ttf'),
      fontBold: _font('NotoSans-Bold.ttf'),
      cizimler: await teklifCizimleri(k),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Her ürünün çizimi ve görünümü kalemden üretilir, PDF çıkar', () async {
    final k = [for (final (i, u) in tumUrunler.values.where((u) => u.altUrunler.isEmpty).indexed) _poz(u, i)];
    final c = await teklifCizimleri(k);
    for (final x in k) {
      for (final a in [x.id, '${x.id}_3d']) {
        expect(c[a]!.sublist(1, 4), ascii.encode('PNG'), reason: '${x.urun.id} $a');
      }
    }
    expect(ascii.decode((await _pdf(k)).sublist(0, 4)), '%PDF');
  });

  test('Çok pozlu teklif sayfalara bölünür (eskiden PDF hiç oluşmuyordu)', () async {
    final b = await _pdf([for (var i = 0; i < 30; i++) _poz(pencere, i)]);
    expect(ascii.decode(b.sublist(0, 4)), '%PDF');
  });

  test('Detaylar kalemin ölçülerini taşır; seçtirilmeyen marka yazılmaz', () {
    final k = Kalem(id: '1', urun: vitrin, etiket: 'P1', enMm: 2400, boyMm: 1800, adet: 2, secimler: const {}, dikeyKayit: 2);
    final d = {for (final (a, b) in k.detaylar) a: b};
    expect(d['En'], '2400 mm');
    expect(d['Boy'], '1800 mm');
    expect(d['Adet'], '2');
    expect(d['Dikey kayıt (soldan)'], '800 / 1600 mm');
    expect(d.containsKey('Marka'), isFalse);
    expect(d.values, isNot(contains('Yok')));
    final kup = {for (final (a, b) in _poz(kupeste, 1).detaylar) a: b};
    expect(kup['Uzunluk'], '1500 mm');
    expect(kup.containsKey('Boy'), isFalse);
  });

  test('Malzeme bilgisi satırlara ayrılır ve ayarlarla saklanır', () {
    const m = 'Et kalınlığı: 1,4 mm\n\n  Not satırı \nBelge: TS: 123';
    expect(malzemeSatirlari(m), [('Et kalınlığı', '1,4 mm'), ('', 'Not satırı'), ('Belge', 'TS: 123')]);
    expect(malzemeSatirlari(''), isEmpty);
    expect(FiyatAyarlari.decode(FiyatAyarlari(malzemeBilgisi: m).encode()).malzemeBilgisi, m);
  });

  testWidgets('PDF gönder düğmesi PDF dosyasını paylaşım menüsüne verir', (t) async {
    SharedPreferences.setMockInitialValues({});
    final cagrilar = <MethodCall>[];
    const kanal = MethodChannel('dev.fluttercommunity.plus/share');
    const yol = MethodChannel('plugins.flutter.io/path_provider');
    final m = t.binding.defaultBinaryMessenger;
    final gecici = Directory.systemTemp.createTempSync();
    addTearDown(() => gecici.deleteSync(recursive: true));
    m.setMockMethodCallHandler(kanal, (c) async {
      cagrilar.add(c);
      return 'ok';
    });
    m.setMockMethodCallHandler(yol, (c) async => gecici.path);
    addTearDown(() {
      m.setMockMethodCallHandler(kanal, null);
      m.setMockMethodCallHandler(yol, null);
    });
    final u = Uygulama()..kalemKaydet(_poz(pencere, 1));
    await t.pumpWidget(MaterialApp(home: TeklifEkrani(u: u)));
    await t.runAsync(() async {
      await t.tap(find.byKey(const Key('pdf_gonder')));
      for (var i = 0; i < 100 && cagrilar.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await t.pump();
      }
    });
    await t.pump();
    expect(find.textContaining('İşlem yapılamadı'), findsNothing);
    final a = cagrilar.single.arguments as Map;
    final dosya = (a['paths'] as List).single as String;
    expect(dosya, endsWith('.pdf'));
    expect(a['mimeTypes'], ['application/pdf']);
    expect(ascii.decode(File(dosya).readAsBytesSync().sublist(0, 4)), '%PDF');
  });
}
