import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/olcu.dart';

/// Ölçü taslaklarını cihazda saklar (internet gerekmez).
class TaslakDeposu {
  static const _anahtar = 'olcu_taslaklari_v1';

  Future<List<OlcuKaydi>> hepsi() async {
    final p = await SharedPreferences.getInstance();
    final ham = p.getString(_anahtar);
    if (ham == null) return [];
    return (jsonDecode(ham) as List)
        .map((e) => OlcuKaydi.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> kaydet(List<OlcuKaydi> liste) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _anahtar, jsonEncode(liste.map((e) => e.toJson()).toList()));
  }
}
