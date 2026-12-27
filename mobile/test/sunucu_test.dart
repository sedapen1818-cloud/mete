import 'package:aluvizyon/data/hesap_servisi.dart';
import 'package:aluvizyon/data/sunucu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final adres = Uri.parse('https://ornek.test/x');

  test('istek aynen gider, Türkçe cevap doğru okunur', () async {
    late http.Request giden;
    final gonder = httpGonder(MockClient((r) async {
      giden = r;
      return http.Response.bytes([0x7b, 0x7d, 0xc4, 0xb0], 200, headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    expect(await gonder('PUT', adres, {'apikey': 'a', 'Content-Type': 'application/json'}, '{"ad":"Şükrü"}'), (200, '{}İ'));
    expect(giden.method, 'PUT');
    expect(giden.headers['apikey'], 'a');
    expect(giden.body, '{"ad":"Şükrü"}');
  });

  test('bağlantı kopması BaglantiHatasi olur', () {
    final gonder = httpGonder(MockClient((r) async => throw http.ClientException('koptu')));
    expect(gonder('GET', adres, const {}, null), throwsA(isA<BaglantiHatasi>()));
  });
}
