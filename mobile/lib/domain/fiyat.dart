import 'olcu.dart';

/// Basit fiyat listesi (kuruş cinsinden, KDV hariç).
/// Gerçek fiyatlar onaylı katalog gelince değiştirilecek.
class FiyatListesi {
  const FiyatListesi({
    this.pvcM2Kurus = 350000,
    this.pvcMinM2 = 1.0,
    this.kupesteMetreKurus = 280000,
    this.kdvOrani = 0.20,
  });

  final int pvcM2Kurus;
  final double pvcMinM2;
  final int kupesteMetreKurus;
  final double kdvOrani;
}

class FiyatSonucu {
  const FiyatSonucu({
    required this.miktar,
    required this.birim,
    required this.araToplamKurus,
    required this.kdvKurus,
  });

  final double miktar;
  final String birim;
  final int araToplamKurus;
  final int kdvKurus;
  int get toplamKurus => araToplamKurus + kdvKurus;
}

/// PVC: alan (m², minimum uygulanır) × birim fiyat × adet.
/// Küpeşte: genişlik (metre) × birim fiyat × adet.
FiyatSonucu fiyatHesapla(OlcuKaydi o, [FiyatListesi f = const FiyatListesi()]) {
  final double miktar;
  final String birim;
  final int birimFiyat;
  switch (o.aile) {
    case UrunAilesi.pvcPencere:
      final alan = o.genislikMm * o.yukseklikMm / 1e6;
      miktar = (alan < f.pvcMinM2 ? f.pvcMinM2 : alan) * o.adet;
      birim = 'm²';
      birimFiyat = f.pvcM2Kurus;
    case UrunAilesi.kupeste:
      miktar = o.genislikMm / 1000 * o.adet;
      birim = 'm';
      birimFiyat = f.kupesteMetreKurus;
  }
  final ara = (miktar * birimFiyat).round();
  return FiyatSonucu(
    miktar: miktar,
    birim: birim,
    araToplamKurus: ara,
    kdvKurus: (ara * f.kdvOrani).round(),
  );
}

String tlYaz(int kurus) {
  final tl = kurus ~/ 100;
  final k = (kurus % 100).toString().padLeft(2, '0');
  final s = tl.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '$s,$k TL';
}
