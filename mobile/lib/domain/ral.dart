/// Doğrama ve boyada en çok kullanılan RAL Classic renkleri.
/// Hex değerleri ekran için yaklaşık karşılıklardır; gerçek renk için
/// fiziksel RAL kartelası esas alınmalıdır.
class RalRenk {
  const RalRenk(this.kod, this.ad, this.hex);
  final String kod;
  final String ad;
  final int hex;
}

const ralKatalogu = [
  RalRenk('1013', 'İnci beyazı', 0xFFEAE6CA),
  RalRenk('1015', 'Açık fildişi', 0xFFE6D690),
  RalRenk('1019', 'Gri bej', 0xFF9E9764),
  RalRenk('1021', 'Kolza sarısı', 0xFFF3DA0B),
  RalRenk('2004', 'Saf turuncu', 0xFFF44611),
  RalRenk('3000', 'Ateş kırmızısı', 0xFFAF2B1E),
  RalRenk('3004', 'Bordo', 0xFF75151E),
  RalRenk('3005', 'Şarap kırmızısı', 0xFF5E2129),
  RalRenk('3020', 'Trafik kırmızısı', 0xFFCC0605),
  RalRenk('5002', 'Lacivert', 0xFF20214F),
  RalRenk('5003', 'Safir mavisi', 0xFF1D1E33),
  RalRenk('5010', 'Gentiyan mavisi', 0xFF0E294B),
  RalRenk('5011', 'Çelik mavisi', 0xFF231A24),
  RalRenk('5015', 'Gök mavisi', 0xFF2271B3),
  RalRenk('6005', 'Yosun yeşili', 0xFF2F4538),
  RalRenk('6009', 'Köknar yeşili', 0xFF31372B),
  RalRenk('6018', 'Sarımsı yeşil', 0xFF57A639),
  RalRenk('7001', 'Gümüş gri', 0xFF8A9597),
  RalRenk('7004', 'Sinyal gri', 0xFF969992),
  RalRenk('7012', 'Bazalt gri', 0xFF4E5754),
  RalRenk('7015', 'Arduvaz gri', 0xFF434750),
  RalRenk('7016', 'Antrasit gri', 0xFF293133),
  RalRenk('7021', 'Siyah gri', 0xFF23282B),
  RalRenk('7022', 'Umbra gri', 0xFF332F2C),
  RalRenk('7024', 'Grafit gri', 0xFF474A51),
  RalRenk('7030', 'Taş gri', 0xFF8B8C7A),
  RalRenk('7035', 'Açık gri', 0xFFD7D7D7),
  RalRenk('7039', 'Kuvars gri', 0xFF6C6960),
  RalRenk('7040', 'Pencere gri', 0xFF9DA1AA),
  RalRenk('7044', 'İpek gri', 0xFFCAC4B0),
  RalRenk('8003', 'Kil kahve', 0xFF734222),
  RalRenk('8011', 'Fındık kahve', 0xFF5B3A29),
  RalRenk('8014', 'Sepya kahve', 0xFF382C1E),
  RalRenk('8017', 'Çikolata kahve', 0xFF45322E),
  RalRenk('8019', 'Gri kahve', 0xFF403A3A),
  RalRenk('9001', 'Krem', 0xFFFDF4E3),
  RalRenk('9002', 'Gri beyaz', 0xFFE7EBDA),
  RalRenk('9003', 'Sinyal beyaz', 0xFFF4F4F4),
  RalRenk('9004', 'Sinyal siyah', 0xFF282828),
  RalRenk('9005', 'Derin siyah', 0xFF0A0A0A),
  RalRenk('9006', 'Beyaz alüminyum', 0xFFA5A5A5),
  RalRenk('9007', 'Gri alüminyum', 0xFF8F8F8F),
  RalRenk('9010', 'Saf beyaz', 0xFFFFFFFF),
  RalRenk('9016', 'Trafik beyazı', 0xFFF6F6F6),
];

RalRenk? ralBul(String kod) {
  final k = kod.replaceAll(RegExp(r'\D'), '');
  for (final r in ralKatalogu) {
    if (r.kod == k) return r;
  }
  return null;
}
