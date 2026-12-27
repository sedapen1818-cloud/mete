import 'dart:math';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kanal = MethodChannel('aluvizyon/cihaz');
const _anahtar = 'cihaz_kimligi';

/// Ücretsiz denemenin aynı cihazda ikinci kez alınmasını önleyen kimlik.
/// Android'de uygulama silinip kurulunca değişmez. Öteki platformlarda ilk
/// açılışta üretilir; uygulama verisi silinirse yenilenir. Sunucu yalnız
/// özetini saklar.
Future<String> cihazKimligi() async {
  try {
    final k = await _kanal.invokeMethod<String>('kimlik');
    if (k != null && k.isNotEmpty) return 'android-$k';
  } on MissingPluginException {
    // Android değil.
  } on PlatformException {
    // Kimlik okunamadı.
  }
  final p = await SharedPreferences.getInstance();
  final eski = p.getString(_anahtar);
  if (eski != null) return eski;
  final r = Random.secure();
  final yeni = [for (var i = 0; i < 16; i++) r.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
  await p.setString(_anahtar, yeni);
  return yeni;
}
