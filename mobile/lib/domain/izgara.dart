/// Bir kaydın geçmediği yer: (kayıt sırası, karşı yöndeki bölme sırası).
typedef Eksik = (int, int);

/// Kayıtların böldüğü pencere. Kayıtlar boydan boya ya da yarım olabilir;
/// yarım kaydın geçmediği bölmeler tek bölge sayılır. Bölgeler her zaman dikdörtgendir.
class Izgara {
  const Izgara._(this.dikey, this.yatay, this.eksikDikey, this.eksikYatay);

  factory Izgara(int dikey, int yatay, [Iterable<Eksik> eksikDikey = const [], Iterable<Eksik> eksikYatay = const []]) {
    final d = {for (final e in eksikDikey) if (e.$1 >= 0 && e.$1 < dikey && e.$2 >= 0 && e.$2 <= yatay) e};
    final y = {for (final e in eksikYatay) if (e.$1 >= 0 && e.$1 < yatay && e.$2 >= 0 && e.$2 <= dikey) e};
    // Boşta biten ya da köşe yapan kayıt olmaz: karşısındaki kayda / kasaya kadar uzar.
    for (var degisti = d.isNotEmpty || y.isNotEmpty; degisti;) {
      degisti = false;
      for (var i = 0; i < dikey; i++) {
        for (var j = 0; j < yatay; j++) {
          final ust = !d.contains((i, j)), alt = !d.contains((i, j + 1));
          final sol = !y.contains((j, i)), sag = !y.contains((j, i + 1));
          if (ust != alt && !(sol && sag)) {
            d.removeAll([(i, j), (i, j + 1)]);
            degisti = true;
          } else if (sol != sag && !(ust && alt)) {
            y.removeAll([(j, i), (j, i + 1)]);
            degisti = true;
          }
        }
      }
    }
    return Izgara._(dikey, yatay, d, y);
  }

  /// Kayıt sayıları.
  final int dikey, yatay;
  final Set<Eksik> eksikDikey, eksikYatay;

  int get sutun => dikey + 1;
  int get satir => yatay + 1;

  bool varMi(bool d, int kayit, int bolme) => !(d ? eksikDikey : eksikYatay).contains((kayit, bolme));

  /// Kaydın geçtiği bölmeler (karşı yönde).
  List<int> parcalar(bool d, int kayit) => [for (var b = 0; b < (d ? satir : sutun); b++) if (varMi(d, kayit, b)) b];

  /// Bölmenin ait olduğu bölge: (ilk sütun, ilk satır, son sütun, son satır).
  (int, int, int, int) bolge(int i) {
    final c = i % sutun, r = i ~/ sutun;
    var c0 = c, c1 = c, r0 = r, r1 = r;
    while (c0 > 0 && !varMi(true, c0 - 1, r)) {
      c0--;
    }
    while (c1 < dikey && !varMi(true, c1, r)) {
      c1++;
    }
    while (r0 > 0 && !varMi(false, r0 - 1, c)) {
      r0--;
    }
    while (r1 < yatay && !varMi(false, r1, c)) {
      r1++;
    }
    return (c0, r0, c1, r1);
  }

  /// Bölgeyi temsil eden bölme (sol üst).
  int temsilci(int i) {
    final (c0, r0, _, _) = bolge(i);
    return r0 * sutun + c0;
  }

  /// [k]. sıraya kayıt ekler; yalnız [gectigi] bölmelerden geçer.
  Izgara ekle(bool d, int k, Set<int> gectigi) {
    final kendi = d ? eksikDikey : eksikYatay, karsi = d ? eksikYatay : eksikDikey;
    return _kur(
      d,
      1,
      [
        for (final (i, b) in kendi) (i >= k ? i + 1 : i, b),
        for (var b = 0; b < (d ? satir : sutun); b++) if (!gectigi.contains(b)) (k, b),
      ],
      [
        for (final (i, b) in karsi) ...[if (b <= k) (i, b), if (b >= k) (i, b + 1)],
      ],
    );
  }

  /// Var olan kaydı [gectigi] bölmelerden de geçirir.
  Izgara uzat(bool d, int k, Set<int> gectigi) => _kur(d, 0, (d ? eksikDikey : eksikYatay).where((e) => e.$1 != k || !gectigi.contains(e.$2)), d ? eksikYatay : eksikDikey);

  Izgara parcaSil(bool d, int k, int bolme) => _kur(d, 0, [...(d ? eksikDikey : eksikYatay), (k, bolme)], d ? eksikYatay : eksikDikey);

  Izgara sil(bool d, int k) {
    final karsi = d ? eksikYatay : eksikDikey;
    return _kur(
      d,
      -1,
      [for (final (i, b) in d ? eksikDikey : eksikYatay) if (i != k) (i > k ? i - 1 : i, b)],
      [
        for (final (i, b) in karsi)
          if (b < k) (i, b) else if (b == k && karsi.contains((i, k + 1))) (i, k) else if (b > k + 1) (i, b - 1),
      ],
    );
  }

  Izgara _kur(bool d, int fark, Iterable<Eksik> kendi, Iterable<Eksik> karsi) =>
      d ? Izgara(dikey + fark, yatay, kendi, karsi) : Izgara(dikey, yatay + fark, karsi, kendi);
}
