import 'package:aluvizyon/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ölçü eklenince toplam görünür', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AluVizyonApp());
    await tester.enterText(find.byKey(const Key('genislik')), '1500');
    await tester.enterText(find.byKey(const Key('yukseklik')), '1200');
    await tester.tap(find.byKey(const Key('ekle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('toplam')), findsOneWidget);
    expect(find.text('7.560,00 TL'), findsWidgets);
  });
}
