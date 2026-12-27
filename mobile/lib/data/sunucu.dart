import 'dart:async';

import 'package:http/http.dart' as http;

import 'hesap_servisi.dart';

/// Üyelik sunucusu. İkisi de herkese açık değerlerdir; yetkiyi veritabanındaki
/// kurallar (RLS) korur. Gizli anahtar buraya yazılmaz.
const _adres = 'https://ellawxlchzcylndcrhkk.supabase.co';
const _anahtar = 'sb_publishable_W6uwql3YtlqglIC2NNmbnw_euh7o6Fs';

HesapServisi hesapServisi() => HesapServisi(adres: _adres, anahtar: _anahtar, gonder: httpGonder(http.Client()));

Gonder httpGonder(http.Client istemci) => (metot, adres, baslik, govde) async {
      final istek = http.Request(metot, adres)..headers.addAll(baslik);
      if (govde != null) istek.body = govde;
      try {
        final c = await http.Response.fromStream(await istemci.send(istek)).timeout(const Duration(seconds: 20));
        return (c.statusCode, c.body);
      } on http.ClientException {
        throw const BaglantiHatasi();
      } on TimeoutException {
        throw const BaglantiHatasi();
      }
    };
