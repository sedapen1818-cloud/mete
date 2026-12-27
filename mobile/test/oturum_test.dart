import 'dart:convert';

import 'package:aluvizyon/data/cihaz_kimligi.dart';
import 'package:aluvizyon/data/hesap_servisi.dart';
import 'package:aluvizyon/domain/abonelik.dart';
import 'package:aluvizyon/main.dart';
import 'package:aluvizyon/state/oturum.dart';
import 'package:aluvizyon/state/uygulama.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Supabase'in kullanılan uçlarını taklit eder.
class SahteSunucu {
  DateTime saat = DateTime.utc(2027, 1, 1, 12);
  bool kapali = false;
  bool onayGerekir = false;
  String durum = 'aktif';
  bool get acik => yonetici || const {'aktif', 'deneme', 'iptal'}.contains(durum);
  bool yonetici = false;
  bool denemeRed = false;
  bool telefonSart = false;
  String? telefon;
  final cihazlar = <String>{};
  bool oturumSilindi = false;
  int yenilemeSayisi = 0;
  String gecerliErisim = 'e0';
  String gecerliYenileme = 'y0';
  String kullanici = 'k1';
  String sifre = 'dogru-sifre';
  bool kodKullanildi = false;
  final List<Map<String, dynamic>> islemler = [];
  final List<Map<String, dynamic>> aboneler = [];

  DateTime get bitis => DateTime.utc(2027, 6, 1);

  String _jeton() {
    yenilemeSayisi++;
    gecerliErisim = 'e$yenilemeSayisi';
    gecerliYenileme = 'y$yenilemeSayisi';
    return jsonEncode({
      'access_token': gecerliErisim,
      'refresh_token': gecerliYenileme,
      'expires_in': 3600,
      'user': {'id': kullanici, 'email': '$kullanici@ornek.test'},
    });
  }

  Future<(int, String)> gonder(String metot, Uri u, Map<String, String> h, String? govde) async {
    await Future<void>.delayed(Duration.zero);
    if (kapali) throw const BaglantiHatasi();
    final g = govde == null ? const <String, dynamic>{} : jsonDecode(govde) as Map<String, dynamic>;
    final yetkili = h['Authorization'] == 'Bearer $gecerliErisim' && !oturumSilindi;
    switch (u.path) {
      case '/auth/v1/token' when u.queryParameters['grant_type'] == 'password':
        if (g['password'] != sifre) return (400, '{"error_code":"invalid_credentials"}');
        return (200, _jeton());
      case '/auth/v1/token':
        if (oturumSilindi || g['refresh_token'] != gecerliYenileme) return (400, '{"error_code":"refresh_token_not_found"}');
        return (200, _jeton());
      case '/auth/v1/signup':
        return onayGerekir ? (200, '{"id":"k1","email":"k1@ornek.test"}') : (200, _jeton());
      case '/auth/v1/recover':
        return (200, '{}');
      case '/auth/v1/verify' when g['type'] == 'phone_change':
        if (!yetkili || g['phone'] != telefon || g['token'] != '654321') return (403, '{"error_code":"otp_expired"}');
        telefonSart = false;
        return (200, _jeton());
      case '/auth/v1/user' when g['phone'] != null:
        if (!yetkili) return (401, '{}');
        telefon = g['phone'] as String;
        return (200, '{}');
      case '/auth/v1/verify':
        if (g['token'] != '123456' || kodKullanildi) return (403, '{"error_code":"otp_expired"}');
        kodKullanildi = true;
        return (200, _jeton());
      case '/auth/v1/user':
        if (!yetkili) return (401, '{}');
        if (g['password'] == sifre) return (422, '{"error_code":"same_password"}');
        sifre = g['password'] as String;
        return (200, '{}');
      case '/auth/v1/logout':
        return (204, '');
      case '/rest/v1/rpc/abonelik_durumum':
        if (!yetkili) return (401, '{"code":"PGRST301"}');
        return (200, jsonEncode([{'durum': durum, 'bitis': bitis.toIso8601String(), 'acik': acik, 'yonetici': yonetici, 'deneme_red': denemeRed, 'telefon_gerekli': telefonSart && durum == 'bekliyor' && !denemeRed}]));
      case '/rest/v1/rpc/deneme_baslat':
        if (!yetkili) return (401, '{}');
        if (telefonSart && durum == 'bekliyor') return (204, '');
        final yeni = cihazlar.add(g['p_cihaz'] as String);
        if (durum == 'bekliyor') yeni ? durum = 'deneme' : denemeRed = true;
        return (204, '');
      case '/rest/v1/abonelikler':
        return yetkili ? (200, jsonEncode(aboneler)) : (401, '{}');
      case '/rest/v1/rpc/abonelik_islem':
        if (!yetkili) return (401, '{}');
        islemler.add(g);
        aboneler.first['durum'] = const {'yil': 'aktif', 'ay': 'aktif'}[g['p_islem']] ?? g['p_islem'];
        return (200, g['p_islem'] == 'iade' ? '90082' : 'null');
      case '/rest/v1/rpc/abonelik_iade_kurus':
        return yetkili ? (200, '90082') : (401, '{}');
    }
    return (404, '{}');
  }

  Oturum oturum() => Oturum(HesapServisi(adres: 'https://ornek.test/', anahtar: 'acik', gonder: gonder, saat: () => saat), cihaz: () async => 'cihaz-1');
}

void main() {
  late SahteSunucu s;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    s = SahteSunucu();
  });

  Future<Oturum> girisli() async {
    final o = s.oturum();
    await o.baslat();
    await o.giris('k1@ornek.test', 'dogru-sifre');
    return o;
  }

  group('Oturum', () {
    test('kayıt yoksa giriş ister, yanlış şifre açmaz', () async {
      final o = s.oturum();
      await o.baslat();
      expect(o.ekran, OturumEkrani.giris);
      await expectLater(o.giris('k1@ornek.test', 'yanlis'), throwsA(isA<HesapHatasi>()));
      expect(o.ekran, OturumEkrani.giris);
    });

    test('iade ve biten süre kapatır; deneme ve iptal dönem sonuna kadar açıktır', () async {
      final o = await girisli();
      expect(o.ekran, OturumEkrani.acik);
      for (final d in ['deneme', 'iptal']) {
        s.durum = d;
        await o.kontrol();
        expect(o.ekran, OturumEkrani.acik, reason: d);
      }
      for (final d in ['iade', 'bitti', 'bekliyor', 'bilinmeyen']) {
        s.durum = d;
        await o.kontrol();
        expect(o.ekran, OturumEkrani.kilitli, reason: d);
      }
      s.durum = 'aktif';
      await o.kontrol();
      expect(o.ekran, OturumEkrani.acik);
    });

    test('deneme aynı cihazda bir kez verilir', () async {
      s.durum = 'bekliyor';
      final o = await girisli();
      expect(o.bilgi!.durum, AbonelikDurumu.deneme);
      await o.cikis();
      s
        ..kullanici = 'k2'
        ..durum = 'bekliyor';
      await o.giris('k2@ornek.test', 'dogru-sifre');
      expect(o.ekran, OturumEkrani.kilitli);
      expect(o.bilgi!.denemeRed, isTrue);
    });

    test('cihaz kimliği kalıcıdır', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final k = await cihazKimligi();
      expect(k.length, 32);
      expect(await cihazKimligi(), k);
    });

    test('yöneticinin aboneliği aranmaz', () async {
      s
        ..durum = 'bekliyor'
        ..yonetici = true;
      expect((await girisli()).ekran, OturumEkrani.acik);
    });

    test('şifre cihaza yazılmaz', () async {
      await girisli();
      final p = await SharedPreferences.getInstance();
      expect(p.getString('oturum_v1'), isNot(contains('dogru-sifre')));
    });

    test('internetsiz 3 gün çalışır, sonra kilitlenir', () async {
      await girisli();
      s.kapali = true;
      s.saat = s.saat.add(const Duration(days: 2, hours: 23));
      final o = s.oturum();
      await o.baslat();
      expect(o.ekran, OturumEkrani.acik);
      s.saat = s.saat.add(const Duration(hours: 2));
      await o.kontrol();
      expect(o.ekran, OturumEkrani.kilitli);
      s.kapali = false;
      await o.kontrol();
      expect(o.ekran, OturumEkrani.acik);
    });

    test('internetsiz: saat geri alınırsa ya da süre dolarsa kilitlenir', () async {
      final o = await girisli();
      s.kapali = true;
      s.saat = s.saat.subtract(const Duration(days: 1));
      await o.kontrol();
      expect(o.ekran, OturumEkrani.kilitli);
      final b = AbonelikBilgisi(durum: AbonelikDurumu.iptal, acik: true, yonetici: false, kontrol: DateTime.utc(2027), bitis: DateTime.utc(2027, 1, 2));
      expect(b.cevrimdisiAcik(DateTime.utc(2027, 1, 1, 12)), isTrue);
      expect(b.cevrimdisiAcik(DateTime.utc(2027, 1, 2, 1)), isFalse);
    });

    test('iade edilen, internet kesilince yeniden açılmaz', () async {
      final o = await girisli();
      s.durum = 'iade';
      await o.kontrol();
      s.kapali = true;
      await o.kontrol();
      expect(o.ekran, OturumEkrani.kilitli);
      expect(o.bilgi!.durum, AbonelikDurumu.iade);
    });

    test('süresi dolan jeton eşzamanlı isteklerde bir kez yenilenir', () async {
      final o = await girisli();
      s.saat = s.saat.add(const Duration(hours: 2));
      final once = s.yenilemeSayisi;
      await Future.wait([o.kontrol(), o.kontrol(), o.aboneler()]);
      expect(s.yenilemeSayisi, once + 1);
      expect(o.ekran, OturumEkrani.acik);
    });

    test('sunucuda silinen oturum giriş ekranına döner', () async {
      final o = await girisli();
      s.oturumSilindi = true;
      await o.kontrol();
      expect(o.ekran, OturumEkrani.giris);
      expect((await SharedPreferences.getInstance()).getString('oturum_v1'), isNull);
    });

    test('çıkıştan sonra gelen cevap oturumu açmaz', () async {
      final o = await girisli();
      final k = o.kontrol();
      await o.cikis();
      await k;
      expect(o.ekran, OturumEkrani.giris);
      expect((await SharedPreferences.getInstance()).getString('oturum_v1'), isNull);
    });
  });

  test('telefon numarası okunur', () {
    for (final t in ['0555 000 00 00', '5550000000', '905550000000', '+90 (555) 000-00-00', '00905550000000']) {
      expect(telefonOku(t), '+905550000000', reason: t);
    }
    expect(telefonOku('+49 1512 3456789'), '+4915123456789');
    for (final t in ['', '02120000000', '555', '+90212', 'abc']) {
      expect(telefonOku(t), isNull, reason: t);
    }
  });

  test('aynı cihazda hesapların verisi ayrıdır, eski veri ilk hesabındır', () async {
    final u = Uygulama();
    await u.yukle();
    u.musteri(ad: 'Eski müşteri');
    await pumpEventQueue();
    await u.yukle(hesap: 'k1');
    expect(u.musteriAdi, 'Eski müşteri');
    await u.yukle(hesap: 'k2');
    expect(u.musteriAdi, '');
    u.musteri(ad: 'İkinci');
    await pumpEventQueue();
    await u.yukle(hesap: 'k1');
    expect(u.musteriAdi, 'Eski müşteri');
    await u.yukle(hesap: 'k2');
    expect(u.musteriAdi, 'İkinci');
  });

  group('Ekran', () {
    Future<Oturum> ac(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final o = s.oturum();
      await t.pumpWidget(AluVizyonApp(uygulama: Uygulama(), oturum: o));
      await t.pumpAndSettle();
      return o;
    }

    Future<void> gir(WidgetTester t, {String sifre = 'dogru-sifre'}) async {
      await t.enterText(find.byKey(const Key('giris_eposta')), 'k1@ornek.test');
      await t.enterText(find.byKey(const Key('giris_sifre')), sifre);
      await t.tap(find.byKey(const Key('giris_gonder')));
      await t.pumpAndSettle();
    }

    testWidgets('giriş → kullanım → iade gelince açık sayfa kapanır', (t) async {
      final o = await ac(t);
      expect(find.byKey(const Key('proje_ev')), findsNothing);
      await gir(t, sifre: 'yanlis-sifre');
      expect(find.text('E-posta ya da şifre yanlış.'), findsOneWidget);
      await gir(t);
      await t.tap(find.byKey(const Key('proje_ev')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('urun_pencere')), findsOneWidget);
      s.durum = 'iade';
      await t.pump(const Duration(minutes: 15));
      await t.pumpAndSettle();
      expect(find.text('Ücretiniz iade edildi'), findsOneWidget);
      expect(find.byKey(const Key('urun_pencere')), findsNothing);
      s.durum = 'aktif';
      await t.tap(find.byKey(const Key('kilit_dene')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('proje_ev')), findsOneWidget);
      await t.tap(find.byKey(const Key('hesap')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('aboneler')), findsNothing);
      await t.tap(find.byKey(const Key('cikis')));
      await t.pumpAndSettle();
      expect(o.ekran, OturumEkrani.giris);
      expect(find.byKey(const Key('giris_gonder')), findsOneWidget);
    });

    testWidgets('üye ol: kısa şifre geçmez, denemesi kullanılmış cihaz açılmaz', (t) async {
      s.durum = 'bekliyor';
      s.cihazlar.add('cihaz-1');
      await ac(t);
      await t.tap(find.byKey(const Key('giris_degistir')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('uye_ad')), 'Usta');
      await gir(t, sifre: 'kisa');
      expect(find.text('En az 8 karakter olmalı'), findsOneWidget);
      await gir(t);
      expect(find.text('Ücretsiz deneme daha önce kullanılmış'), findsOneWidget);
    });

    testWidgets('deneme telefon doğrulanınca başlar', (t) async {
      s
        ..durum = 'bekliyor'
        ..telefonSart = true;
      final o = await ac(t);
      await gir(t);
      Future<void> gonder(String alan, String deger) async {
        await t.enterText(find.byKey(Key(alan)), deger);
        await t.tap(find.byKey(const Key('telefon_gonder')));
        await t.pumpAndSettle();
      }

      await gonder('telefon_no', '0212 000 00 00');
      expect(s.telefon, isNull);
      await gonder('telefon_no', '0555 000 00 00');
      expect(s.telefon, '+905550000000');
      await gonder('telefon_kod', '000000');
      expect(find.textContaining('Kod yanlış'), findsOneWidget);
      expect(o.ekran, OturumEkrani.kilitli);
      await gonder('telefon_kod', '654321');
      expect(find.byKey(const Key('proje_ev')), findsOneWidget);
      expect(o.bilgi!.durum, AbonelikDurumu.deneme);
    });

    testWidgets('şifremi unuttum: yanlış kod, aynı şifre, sonra yeni şifre', (t) async {
      s.durum = 'iade';
      final o = await ac(t);
      await t.enterText(find.byKey(const Key('giris_eposta')), 'k1@ornek.test');
      await t.tap(find.byKey(const Key('sifre_unuttum')));
      await t.pumpAndSettle();
      Future<void> gonder() async {
        await t.tap(find.byKey(const Key('sifre_gonder')));
        await t.pumpAndSettle();
      }

      await gonder();
      await t.enterText(find.byKey(const Key('sifre_kod')), '000000');
      await t.enterText(find.byKey(const Key('sifre_yeni')), 'dogru-sifre');
      await gonder();
      expect(find.textContaining('Kod yanlış'), findsOneWidget);
      await t.enterText(find.byKey(const Key('sifre_kod')), '123456');
      await gonder();
      expect(find.textContaining('eskisinden farklı'), findsOneWidget);
      expect(o.ekran, OturumEkrani.giris);
      await t.enterText(find.byKey(const Key('sifre_yeni')), 'yepyeni-sifre');
      await gonder();
      expect(s.sifre, 'yepyeni-sifre');
      // Şifre yenilemek iade kilidini açmaz.
      expect(find.text('Ücretiniz iade edildi'), findsOneWidget);
      expect(find.byKey(const Key('sifre_gonder')), findsNothing);
    });

    testWidgets('yönetici: ödeme alıp uzatır, iptal eder, kalan tutarı görüp iade eder', (t) async {
      s.yonetici = true;
      s.aboneler.add({'kullanici_id': 'k2', 'eposta': 'usta@ornek.test', 'ad': 'Usta', 'durum': 'deneme', 'bitis': '2027-05-01T00:00:00Z'});
      await ac(t);
      await gir(t);
      Future<void> bas(String k) async {
        await t.tap(find.byKey(Key(k)));
        await t.pumpAndSettle();
      }

      await bas('hesap');
      await bas('aboneler');
      expect(find.textContaining('Ücretsiz deneme · bitiş 01.05.2027'), findsOneWidget);
      await bas('abone_k2');
      expect(find.byKey(const Key('islem_iade')), findsNothing);
      await bas('islem_yil');
      await t.enterText(find.byKey(const Key('odeme_tutar')), '1.200');
      await t.pump();
      await bas('odeme_kaydet');
      expect(s.islemler.last, {'p_kullanici': 'k2', 'p_islem': 'yil', 'p_kurus': 120000});
      await bas('abone_k2');
      await bas('islem_iptal');
      expect(find.textContaining('01.05.2027 tarihine kadar kullanmaya devam eder'), findsOneWidget);
      expect(s.islemler, hasLength(1));
      await bas('abone_onay');
      expect(s.islemler.last, {'p_kullanici': 'k2', 'p_islem': 'iptal'});
      await bas('abone_k2');
      await bas('islem_iade');
      expect(find.textContaining('900,82'), findsOneWidget);
      await bas('abone_onay');
      expect(s.islemler.last, {'p_kullanici': 'k2', 'p_islem': 'iade'});
      expect(find.textContaining('İade edildi'), findsOneWidget);
    });
  });
}
