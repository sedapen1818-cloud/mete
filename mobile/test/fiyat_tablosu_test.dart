import 'dart:convert';
import 'dart:typed_data';

import 'package:aluvizyon/data/excel.dart';
import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/fiyat_tablosu.dart';
import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/karsilastir.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:aluvizyon/domain/teklif_kaydi.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bütün fiyat ve seri adları TEMSİLİDİR.
void main() {
  final a = FiyatAyarlari()
      .seriYaz(ad: 'Örnek PVC 70', aluminyum: false, kurus: 32050)
      .seriYaz(ad: 'Örnek Alü 60', aluminyum: true, kurus: 41000, gramM: 1250);
  final pvc = a.seriler[0], alu = a.seriler[1];

  Kalem poz(Urun u, {Map<String, int> sec = const {}, ProfilSeri? s}) => Kalem(
      id: '1', urun: u, etiket: 'P', enMm: 1500, boyMm: 1200, adet: 1, secimler: sec, seriId: s?.id, seriAd: s?.ad);

  FiyatYukleme oku(String m, [FiyatAyarlari? x]) => tabloOku(metniAyir(m), x ?? a);

  test('Fiyat metni okuma', () {
    for (final (m, k) in [('1.500,50', 150050), ('1,500.50', 150050), ('1500.5', 150050), ('1.500', 150000), ('320 TL', 32000), ('₺1.234.567,8', 123456780), ('250,335', 25034), ('0,5', 50)]) {
      expect(fiyatOku(m), k, reason: m);
    }
    for (final m in ['', '-5', 'abc', '10 €', '1.50,00', '1,2,3', '#YOK']) {
      expect(fiyatOku(m), isNull, reason: m);
    }
    expect(fiyatOku('10 €', ParaBirimi.eur), 1000);
    expect(gramOku('1,25'), 1250);
    expect(gramOku('1.2346'), 1235);
    expect(gramOku('0'), isNull);
    expect(gramOku('25'), isNull);
  });

  test('Seri fiyatı hesaba girer: PVC mtül, alüminyum kg × ağırlık', () {
    // Çevre 5,4 m; cam 1,8 m² × 900 × 1,10 = 1782,00
    expect(kalemHesapla(poz(pencere, s: pvc), a).satirlar.first.kurus, (5.4 * 32050).round() + 178200);
    expect(kalemHesapla(poz(pencere, sec: {'Sistem': 1}, s: alu), a).satirlar.first.kurus, (5.4 * 1.25 * 41000).round() + 178200);
  });

  test('Yönetici serisinde hazır seri katsayısı ayrıca uygulanmaz', () {
    expect(kalemHesapla(poz(pencere, sec: {'Seri': 1}, s: pvc), a).netKurus, kalemHesapla(poz(pencere, s: pvc), a).netKurus);
  });

  test('Malzeme uymayan seri uygulanmaz; seri eklemek serisiz pozu değiştirmez', () {
    final genel = kalemHesapla(poz(pencere), FiyatAyarlari()).netKurus;
    expect(kalemHesapla(poz(pencere), a).netKurus, genel);
    expect(kalemHesapla(poz(pencere, s: alu), a).netKurus, genel);
  });

  test('Aynı seri listesi pencere, kapı ve vitrinde geçerli', () {
    for (final (u, sec) in [(pencere, {'Sistem': 1}), (kapi, {'Tip': 1}), (vitrin, {'Seri': 1})]) {
      expect(kalemHesapla(poz(u, sec: sec, s: alu), a).aciklama, contains('Örnek Alü 60'), reason: u.id);
    }
  });

  test('Teklif metninde seri adı görünür, hazır marka ve seri görünmez', () {
    final o = poz(pencere, s: pvc).ozet;
    expect(o, contains('Örnek PVC 70'));
    expect(o, isNot(contains('Fıratpen')));
    expect(o, isNot(contains('Standart')));
  });

  test('Silinen seri listeden çıkar, açık teklifte fiyatı korunur', () {
    final s = a.kopya(seriler: [for (final x in a.seriler) x.kopya(aktif: false)]);
    expect(s.aktifSeriler(aluminyum: false), isEmpty);
    expect(kalemHesapla(poz(pencere, s: pvc), s).netKurus, kalemHesapla(poz(pencere, s: pvc), a).netKurus);
    expect(s.seriYaz(ad: 'örnek pvc 70', aluminyum: false, kurus: 100).seriler.length, 2);
  });

  test('Seri kalıcıdır: ayar ve poz JSON gidiş-dönüş', () {
    expect(FiyatAyarlari.decode(a.encode()).encode(), a.encode());
    final k = Kalem.fromJson(jsonDecode(jsonEncode(poz(pencere, s: pvc).toJson())) as Map<String, dynamic>)!;
    expect((k.seriId, k.seriAd), (pvc.id, pvc.ad));
  });

  test('Arşiv kaydı yalnız kullanılan seriyi saklar ve yeniden aynı tutarı verir', () {
    final k = poz(pencere, s: pvc);
    final t = TeklifKaydi.olustur(
        no: 'T', revizyon: 1, tarih: DateTime(2026), musteriAdi: '', musteriTelefon: '', projeId: 'ev', projeAd: 'Ev', fiyatSurumu: 1, kalemler: [k], ayarlar: a, ekler: const TeklifEkleri());
    expect(t.ayarlar.seriler.map((s) => s.id), [pvc.id]);
    expect(teklifHesapla(t.kalemler, t.ayarlar).toplam, t.toplam);
  });

  test('Karşılaştırmada seri yalnız aynı malzemede korunur', () {
    expect(senaryoUygula(poz(pencere, s: pvc), varsayilanSenaryolar[0]).seriId, pvc.id);
    expect(senaryoUygula(poz(pencere, s: pvc), varsayilanSenaryolar[1]).seriId, isNull);
  });

  test('Verilen liste değiştirilmeden yüklenirse hiçbir fiyat değişmez (metin ve Excel)', () {
    for (final t in [metniAyir(tabloMetni(fiyatTablosu(a))), xlsxOku(xlsxYaz(fiyatTablosu(a)))]) {
      final y = tabloOku(t, a);
      expect(y.hatalar, isEmpty);
      expect(y.degisiklikler, isEmpty);
      expect(y.ayni, fiyatTablosu(a).length - 1);
      expect(y.sonuc.encode(), a.encode());
    }
  });

  test('Yeni seri eklenir, var olan güncellenir, listede olmayan değişmez', () {
    final y = oku('Tür\tAd\tBirim\tFiyat\tKg/m\n'
        'PVC\tYeni PVC\tmtül\t275,50\t\n'
        'ALÜMİNYUM SERİ\törnek ALÜ 60\tkg\t420\t\n'
        'Ürün\tKepenk\tm2\t2.750\t\n'
        'Genel\tNakliye\t\t0\t');
    expect(y.hatalar, isEmpty);
    expect(y.degisiklikler.length, 4);
    expect(y.sonuc.seriAdla('Yeni PVC', aluminyum: false)!.kurus, 27550);
    final g = y.sonuc.seriBul(alu.id, aluminyum: true)!;
    expect((g.kurus, g.gramM), (42000, 1250));
    expect(y.sonuc.fiyat(kepenk).kurus, 275000);
    expect(y.sonuc.nakliye, 0);
    expect(y.sonuc.seriBul(pvc.id, aluminyum: false)!.kurus, 32050);
    expect(y.sonuc.pvcMtul, a.pvcMtul);
  });

  test('Hatalı satırlar tahmin edilmez, satır numarasıyla atlanır', () {
    final y = oku('Tür;Ad;Birim;Fiyat;Kg/m\n'
        'PVC seri;A;kg;100;\n'
        'Alüminyum seri;B;kg;yok;\n'
        '\n'
        'Çelik;C;kg;100;\n'
        'Ürün;Uçan kapı;m²;100;\n'
        'Alüminyum seri;D;kg;100;99\n'
        'PVC seri;E;mtül;0;\n'
        'PVC seri;F;mtül;100;\n'
        'PVC seri;f;mtül;200;');
    expect(y.hatalar.map((h) => h.$1), [2, 3, 5, 6, 7, 8, 10]);
    expect(y.degisiklikler.single.ad, 'F');
    expect(y.sonuc.seriAdla('F', aluminyum: false)!.kurus, 10000);
  });

  test('Başlıksız veya boş tablo reddedilir', () {
    expect(oku('').hatalar, isNotEmpty);
    expect(oku('PVC;A;mtül;100').hatalar.single.$2, contains('Başlık'));
  });

  group('Excel dosyası', () {
    Uint8List kitap(String satirlar, {String ortak = ''}) {
      final z = Archive();
      void ekle(String ad, String s) => z.addFile(ArchiveFile.bytes(ad, utf8.encode(s)));
      ekle('xl/workbook.xml', '<workbook xmlns:r="r"><sheets><sheet name="S" r:id="x"/></sheets></workbook>');
      ekle('xl/_rels/workbook.xml.rels', '<Relationships><Relationship Id="x" Target="worksheets/sheet7.xml"/></Relationships>');
      ekle('xl/sharedStrings.xml', '<sst>$ortak</sst>');
      ekle('xl/worksheets/sheet7.xml', '<worksheet><sheetData>$satirlar</sheetData></worksheet>');
      return ZipEncoder().encodeBytes(z);
    }

    test('Ortak metin, zengin metin, boş hücre, formül ve kayan nokta', () {
      final t = dosyaOku(kitap(
          '<row r="1"><c r="A1" t="s"><v>0</v></c><c r="C1" t="s"><v>1</v></c></row>'
          '<row r="3"><c r="B3"><f>A1*2</f><v>250.30000000000001</v></c><c r="C3" t="str"><v>x</v></c></row>',
          ortak: '<si><t>Tür</t></si><si><r><t>Fi</t></r><r><t>yat</t></r><rPh><t>no</t></rPh></si>'));
      expect(t, [
        ['Tür', '', 'Fiyat'],
        <String>[],
        ['', '250,3', 'x'],
      ]);
    });

    test('Bozuk, eski ve ilgisiz dosya anlaşılır hata verir', () {
      for (final b in [
        Uint8List.fromList([0x50, 0x4B, 3, 4, 9, 9]),
        Uint8List.fromList([0xD0, 0xCF, 0x11, 0xE0]),
        Uint8List.fromList([1, 0, 2, 3, 4]),
        kitap('<row r="1"><c r="A1" t="s"><v>5</v></c></row>'),
        kitap('<row r="900000"><c r="A900000"><v>1</v></c></row>'),
      ]) {
        expect(() => dosyaOku(b), throwsA(isA<ExcelHatasi>()));
      }
    });

    test('Türkçe Windows CSV', () {
      final t = dosyaOku(Uint8List.fromList([...latin1.encode('Tür;Ad;Fiyat\nPVC;Iþýk;5')]));
      expect(t[1][1], 'Işık');
    });
  });
}
