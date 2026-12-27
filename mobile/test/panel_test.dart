import 'dart:convert';

import 'package:aluvizyon/domain/ayarlar.dart';
import 'package:aluvizyon/domain/katalog.dart';
import 'package:aluvizyon/main.dart';
import 'package:aluvizyon/state/uygulama.dart';
import 'package:aluvizyon/ui/fiyat_yukle_ekrani.dart';
import 'package:aluvizyon/ui/kalem_ekrani.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seri adları ve fiyatlar TEMSİLİDİR.
void main() {
  Future<Uygulama> hazirla(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final u = Uygulama();
    await u.yukle();
    return u;
  }

  Future<void> bas(WidgetTester t, String key) async {
    await t.ensureVisible(find.byKey(Key(key)));
    await t.tap(find.byKey(Key(key)));
    await t.pumpAndSettle();
  }

  Future<void> panelAc(WidgetTester t, Uygulama u) async {
    await t.pumpWidget(AluVizyonApp(uygulama: u));
    await t.tap(find.byTooltip('Yönetici paneli'));
    await t.pumpAndSettle();
  }

  testWidgets('Panelde PVC ve alüminyum serisi eklenir, düzenlenir, silinir', (t) async {
    final u = await hazirla(t);
    await panelAc(t, u);
    await bas(t, 'seri_ekle_pvc');
    expect(find.byKey(const Key('seri_kg')), findsNothing);
    await bas(t, 'seri_tamam');
    expect(find.text('Seri adını yazın'), findsOneWidget);
    await t.enterText(find.byKey(const Key('seri_ad')), 'Örnek 70');
    await t.enterText(find.byKey(const Key('seri_fiyat')), '1.250,50');
    await bas(t, 'seri_tamam');
    await bas(t, 'seri_ekle_alu');
    await t.enterText(find.byKey(const Key('seri_ad')), 'Örnek 60');
    await t.enterText(find.byKey(const Key('seri_fiyat')), '400');
    await t.enterText(find.byKey(const Key('seri_kg')), '1,25');
    await bas(t, 'seri_tamam');
    await bas(t, 'panel_kaydet');
    expect(u.ayarlar.seriler.map((s) => (s.ad, s.aluminyum, s.kurus, s.gramM)), [('Örnek 70', false, 125050, 0), ('Örnek 60', true, 40000, 1250)]);

    await t.tap(find.byTooltip('Yönetici paneli'));
    await t.pumpAndSettle();
    await bas(t, 'panel_seri_${u.ayarlar.seriler.first.id}');
    await bas(t, 'seri_sil');
    await bas(t, 'panel_kaydet');
    expect(u.ayarlar.aktifSeriler(aluminyum: false), isEmpty);
  });

  testWidgets('Panelden kaydetmeden çıkarken sorar', (t) async {
    final u = await hazirla(t);
    await panelAc(t, u);
    await t.tap(find.text('Fiyatlar'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('pvc_mtul')), '999');
    await t.pump();
    await t.pageBack();
    await t.pumpAndSettle();
    await bas(t, 'cikis_vazgec');
    expect(find.byTooltip('Yönetici paneli'), findsOneWidget);
    expect(u.ayarlar.pvcMtul, 25000);
  });

  testWidgets('Seri kutusu PVC, alüminyum ve vitrinde aynı; malzemeye göre süzülür', (t) async {
    final u = await hazirla(t);
    await u.ayarKaydet(u.ayarlar.seriYaz(ad: 'Ortak PVC', aluminyum: false, kurus: 50000).seriYaz(ad: 'Ortak Alü', aluminyum: true, kurus: 60000));
    for (final (urun, alu) in [(pencere, false), (pencere, true), (vitrin, true)]) {
      await t.pumpWidget(MaterialApp(key: UniqueKey(), home: KalemEkrani(u: u, urun: urun)));
      if (urun == pencere && alu) {
        await t.scrollUntilVisible(find.widgetWithText(ChoiceChip, 'Alüminyum'), 200, scrollable: find.byType(Scrollable).first);
        await t.tap(find.widgetWithText(ChoiceChip, 'Alüminyum'));
        await t.pumpAndSettle();
      }
      await t.scrollUntilVisible(find.byKey(const Key('seri_kutusu')), 200, scrollable: find.byType(Scrollable).first);
      final once = t.widget<Text>(find.byKey(const Key('anlik_fiyat'))).data;
      await bas(t, 'seri_kutusu');
      expect(find.text('Ortak PVC'), alu ? findsNothing : findsOneWidget);
      expect(find.text('Isı yalıtımlı'), findsNothing);
      await t.tap(find.text(alu ? 'Ortak Alü' : 'Ortak PVC'));
      await t.pumpAndSettle();
      expect(find.text(alu ? 'Ortak Alü' : 'Ortak PVC'), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const Key('anlik_fiyat'))).data, isNot(once));
    }
  });

  testWidgets('Dosyadan yükleme: önce gösterir, uygulayınca döndürür', (t) async {
    await hazirla(t);
    FiyatAyarlari? sonuc;
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => sonuc = await Navigator.push<FiyatAyarlari>(
            c,
            MaterialPageRoute(
              builder: (_) => FiyatYukleEkrani(ayarlar: FiyatAyarlari(), dosyaSec: () async => utf8.encode('Tür;Ad;Birim;Fiyat\nPVC seri;Dosya serisi;mtül;300\nPVC seri;Bozuk;kg;1')),
            ),
          ),
          child: const Text('ac'),
        ),
      ),
    ));
    await t.tap(find.text('ac'));
    await t.pumpAndSettle();
    await bas(t, 'excel_sec');
    expect(find.text('1 fiyat değişecek, 0 fiyat aynı, 1 satır atlanacak.'), findsOneWidget);
    expect(find.textContaining('Satır 3:'), findsOneWidget);
    await bas(t, 'excel_uygula');
    expect(sonuc!.seriler.single.ad, 'Dosya serisi');
  });
}
