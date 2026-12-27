import 'ayarlar.dart';
import 'hesap.dart';

/// İnşaat karşılaştırma senaryosu: kalemlerdeki seçim gruplarını topluca
/// değiştirir (ör. tüm pencereler alüminyum + monoblok).
class Senaryo {
  const Senaryo(this.ad, this.secimler);
  final String ad;

  /// Grup adı → seçenek adı. Grubu olmayan kalemler aynen kalır.
  final Map<String, String> secimler;
}

/// VARSAYIM: inşaatta en çok karşılaştırılan üç seçenek.
const varsayilanSenaryolar = [
  Senaryo('PVC', {'Sistem': 'PVC', 'Panjur': 'Yok'}),
  Senaryo('Alüminyum', {'Sistem': 'Alüminyum', 'Panjur': 'Yok'}),
  Senaryo('Alüminyum + monoblok', {'Sistem': 'Alüminyum', 'Panjur': 'Monoblok'}),
];

Kalem senaryoUygula(Kalem k, Senaryo s) {
  final yeni = {...k.secimler};
  for (final g in k.urun.gruplar) {
    final hedef = s.secimler[g.ad];
    if (hedef == null) continue;
    final i = g.secenekler.indexWhere((x) => x.ad == hedef);
    if (i >= 0) yeni[g.ad] = i;
  }
  // Seri yalnız malzemesi değişmeyen senaryoda korunur.
  final ayniMalzeme = aluminyumSecili(k.urun, yeni) == k.aluminyumMu;
  return Kalem(
    id: k.id,
    urun: k.urun,
    etiket: k.etiket,
    enMm: k.enMm,
    boyMm: k.boyMm,
    adet: k.adet,
    secimler: yeni,
    ralKodu: k.ralKodu,
    seriId: ayniMalzeme ? k.seriId : null,
    seriAd: ayniMalzeme ? k.seriAd : null,
  );
}

class SenaryoSonucu {
  const SenaryoSonucu(this.senaryo, this.daireBasi, this.toplam);
  final Senaryo senaryo;

  /// KDV dahil, bir daire için.
  final int daireBasi;

  /// KDV dahil, tüm daireler.
  final int toplam;
}

/// Pozlar bir daireyi temsil eder; toplam = daire başı × daire sayısı.
/// Nakliye proje başına bir kez sayılır.
List<SenaryoSonucu> karsilastir(
  List<Kalem> pozlar,
  FiyatAyarlari a,
  int daireSayisi, [
  List<Senaryo> senaryolar = varsayilanSenaryolar,
]) {
  final d = daireSayisi < 1 ? 1 : daireSayisi;
  final nakliyesiz = a.kopya(nakliye: 0);
  return [
    for (final s in senaryolar)
      () {
        final ks = [for (final k in pozlar) senaryoUygula(k, s)];
        final daire = teklifHesapla(ks, nakliyesiz);
        final net = daire.araToplam * d + (pozlar.isEmpty ? 0 : a.nakliye);
        final toplam = net + (net * a.kdvPct / 100).round();
        return SenaryoSonucu(s, daire.toplam, toplam);
      }(),
  ];
}
