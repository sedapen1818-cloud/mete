import 'package:aluvizyon/domain/hesap.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:aluvizyon/state/uygulama.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ADR-004: kayıtlı teklif fiyat değişiminden etkilenmez. Fiyatlar TEMSİLİ.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Kalem k(String id) => Kalem(id: id, urun: pencere, etiket: 'P$id', enMm: 1500, boyMm: 1200, adet: 1, secimler: const {});

  Future<Uygulama> hazir() async {
    SharedPreferences.setMockInitialValues({});
    final u = Uygulama();
    await u.yukle();
    u.musteri(ad: 'Test Müşteri');
    u.kalemKaydet(k('1'));
    u.eklerAyarla(const TeklifEkleri(iskontoPct: 5, ekMaliyetKurus: 10000));
    return u;
  }

  test('Fiyat değişince kayıtlı teklif değişmez, aktif teklif değişir', () async {
    final u = await hazir();
    final kayit = await u.teklifKaydet(simdi: DateTime(2026, 12, 10, 21, 0));
    final eskiToplam = kayit.toplam;
    expect(eskiToplam, u.sonuc.toplam);
    expect(kayit.no, 'T-20261210-2100');
    expect(kayit.revizyon, 1);

    await u.ayarKaydet(u.ayarlar.kopya(pvcMtul: u.ayarlar.pvcMtul * 2, kdvPct: 10));
    expect(u.sonuc.toplam, isNot(eskiToplam));
    expect(u.arsiv.single.toplam, eskiToplam);
    expect(u.arsiv.single.satirlar.single.netKurus, kayit.satirlar.single.netKurus);

    // Uygulama yeniden açılınca da aynı.
    final u2 = Uygulama();
    await u2.yukle();
    expect(u2.arsiv.single.toplam, eskiToplam);
    expect(u2.arsiv.single.kdv, kayit.kdv);
    expect(u2.fiyatSurumu, kayit.fiyatSurumu + 1);
  });

  test('Kayıttaki ayarlarla yeniden hesap aynı sonucu verir (PDF tutarlılığı)', () async {
    final u = await hazir();
    final kayit = await u.teklifKaydet();
    await u.ayarKaydet(u.ayarlar.kopya(camM2: 1));
    final s = teklifHesapla(kayit.kalemler, kayit.ayarlar, kayit.ekler);
    expect(s.toplam, kayit.toplam);
    expect(s.iskonto, kayit.iskonto);
    expect(s.ekMaliyet, kayit.ekMaliyet);
  });

  test('Revizyon: güncel fiyatla yeni kayıt, eski revizyon korunur', () async {
    final u = await hazir();
    final r1 = await u.teklifKaydet(simdi: DateTime(2026, 12, 10, 21, 0));
    await u.ayarKaydet(u.ayarlar.kopya(pvcMtul: u.ayarlar.pvcMtul * 2));
    u.yeniTeklif();
    expect(u.kalemler, isEmpty);
    u.revizyonAc(r1);
    expect(u.kalemler, hasLength(1));
    expect(u.ekler.iskontoPct, 5);
    final r2 = await u.teklifKaydet(simdi: DateTime(2026, 12, 11, 9, 0));
    expect(r2.no, r1.no);
    expect(r2.revizyon, 2);
    expect(r2.etiket, '${r1.no} rev.2');
    expect(r2.toplam, greaterThan(r1.toplam));
    expect(u.arsiv.map((x) => x.revizyon), [2, 1]);
    expect(u.arsiv.last.toplam, r1.toplam);
  });

  test('Aynı dakikada iki yeni teklif farklı numara alır', () async {
    final u = await hazir();
    final t = DateTime(2026, 12, 10, 21, 0);
    final a = await u.teklifKaydet(simdi: t);
    u.yeniTeklif();
    u.kalemKaydet(k('2'));
    final b = await u.teklifKaydet(simdi: t);
    expect(a.no, isNot(b.no));
    expect(b.revizyon, 1);
  });
}
