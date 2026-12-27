import 'package:aluvizyon/main.dart';
import 'package:aluvizyon/state/uygulama.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> ortala(WidgetTester t, Finder f) async {
  await Scrollable.ensureVisible(t.element(f), alignment: 0.4);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Akış: proje → ürün → ölçü → teklif', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final u = Uygulama();
    await u.yukle();
    await tester.pumpWidget(AluVizyonApp(uygulama: u));
    await tester.tap(find.byKey(const Key('proje_ev')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('urun_pencere')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('anlik_fiyat')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('en')), 300, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byKey(const Key('en')), '100');
    await tester.pump();
    expect(find.text('En 200–20000 mm olmalı'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('en')), '1500');
    await tester.pump();
    await tester.tap(find.byKey(const Key('kalem_ekle')));
    await tester.pumpAndSettle();
    expect(u.kalemler, hasLength(1));
    await tester.tap(find.byKey(const Key('teklife_git')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('genel_toplam')), findsOneWidget);
  });

  testWidgets('Panel: fiyat değişince kaydedilir', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final u = Uygulama();
    await u.yukle();
    await tester.pumpWidget(AluVizyonApp(uygulama: u));
    await tester.tap(find.byTooltip('Yönetici paneli'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fiyatlar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pvc_mtul')), '275');
    await tester.enterText(find.byKey(const Key('alu_kg')), '320');
    await tester.tap(find.byKey(const Key('panel_kaydet')));
    await tester.pumpAndSettle();
    expect(u.ayarlar.pvcMtul, 27500);
    expect(u.ayarlar.aluKg, 32000);
  });

  testWidgets('İnşaat: daire sayısı ve karşılaştırma görünür', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final u = Uygulama();
    await u.yukle();
    await tester.pumpWidget(AluVizyonApp(uygulama: u));
    await tester.tap(find.byKey(const Key('proje_insaat')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('urun_pencere')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('kalem_ekle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('teklife_git')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('daire')), '24');
    await tester.pumpAndSettle();
    expect(u.daireSayisi, 24);
    expect(find.byKey(const Key('senaryo_Alüminyum + monoblok')), findsOneWidget);
  });

  testWidgets('RAL kataloğundan renk seçilir', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final u = Uygulama();
    await u.yukle();
    await tester.pumpWidget(AluVizyonApp(uygulama: u));
    await tester.tap(find.byKey(const Key('proje_ev')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('urun_pencere')));
    await tester.pumpAndSettle();
    final sekme = find.byKey(const Key('sekme_Renk'));
    await tester.scrollUntilVisible(sekme, 300, scrollable: find.byType(Scrollable).first);
    await ortala(tester, sekme);
    await tester.tap(sekme);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'RAL (özel kod)'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'RAL (özel kod)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('ral_katalog')), 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ral_katalog')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('ral_7016')), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.byKey(const Key('ral_7016')));
    await tester.pumpAndSettle();
    expect(find.text('Antrasit gri'), findsOneWidget);
  });

  testWidgets('Poz ekle: aynı üründen yeni poz açılır, kayıt sayısı sınırsız', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final u = Uygulama();
    await u.yukle();
    await tester.pumpWidget(AluVizyonApp(uygulama: u));
    await tester.tap(find.byKey(const Key('proje_ev')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('urun_pencere')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('dikey_arti')), 200, scrollable: find.byType(Scrollable).first);
    await ortala(tester, find.byKey(const Key('dikey_arti')));
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('dikey_arti')));
      await tester.pump();
    }
    await tester.pump();
    expect(find.byKey(const Key('kayit_x'), skipOffstage: false), findsOneWidget);
    await tester.tap(find.byKey(const Key('poz_ekle')));
    await tester.pumpAndSettle();
    expect(u.kalemler, hasLength(1));
    expect(u.kalemler.first.dikeyKayit, 4);
    expect(find.byKey(const Key('poz_ekle')), findsOneWidget);
    await tester.tap(find.byKey(const Key('kalem_ekle')));
    await tester.pumpAndSettle();
    expect(u.kalemler, hasLength(2));
  });
}
