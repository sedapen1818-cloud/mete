# Hesap spesifikasyonu

Durum: **Onaylandı (2026-12-10, kural sürümü 1; L/U cephe toplamı 2026-12-27, kural sürümü 2).** S1–S6 iş sahibi tarafından onaylandı. Kod: `mobile/lib/domain/hesap.dart`, `para.dart`.

## Birimler
- Ölçü: tam sayı mm. m = mm / 1000; m² = en_mm × boy_mm / 1.000.000.
- Para: tam sayı **kuruş**. Yüzdeler (fire, kâr, iskonto, KDV) baz puana çevrilip tam sayıyla çarpılır ve kuruşa **yarım yukarı** (sıfırdan uzağa) yuvarlanır (`para.dart`). Kalan `double` kullanımı: malzeme miktarı × birim fiyat (m², mtül, kg); bu adım Decimal'e sonraki işte taşınacak (ADR-003).
- Tutarlar KDV hariç saklanır; para birimi ayarlardan.

## Kalem (poz) hesabı — mevcut sıra
1. **Malzeme** = profil + cam (+ ek ürünler: sineklik, kepenk, zip...).
   - Alüminyum: profil metre × kg/m × alüminyum kg fiyatı; Excel kesim programı varsa kesim listesindeki toplam kg × kg fiyatı. L/U sürme ve giyotinde her cephe için ayrı kesim listesi çıkar, kg ve cam m² toplanır (iş sahibi onayı 2026-12-27).
   - PVC: mtül × mtül fiyatı.
   - Pozda yönetici panelinden eklenmiş bir **seri** seçiliyse ortak fiyat yerine serinin fiyatı kullanılır (PVC mtül, alüminyum kg + serinin kg/m ağırlığı; ağırlık boşsa ortalama). Hazır "Seri" katsayısı bu durumda uygulanmaz, diğer katsayılar (Sistem, Kanat, Renk...) uygulanır. Serisiz pozların hesabı değişmez (2026-12-27).
   - Doğrama mtül = çevre + orta kayıtların gerçek boyu; yarım kayıt yalnız geçtiği uzunluk kadar sayılır (2026-12-27).
   - Bir pozda farklı kanat tipleri varsa katsayı, elle çizimde en yüksek katsayılı kanattan alınır; sol/sağ menteşe katsayısı aynıdır.
   - Cam: m² × cam m² fiyatı × cam tipi katsayısı × (1 + cam firesi %).
   - Her bileşen kuruşa yuvarlanır.
2. **Aksesuar** (ürüne göre).
3. **Fire** = malzeme × fire % (kuruşa yuvarlanır). Not: cam firesi ayrıca 1. adımda eklenir; fire % aksesuara uygulanmaz.
4. **İşçilik** = alan m² × işçilik m² fiyatı (doğrusal ürünlerde metre).
5. **Montaj** = montaj adet fiyatı × adet.
6. **Maliyet** = malzeme + aksesuar + fire + işçilik + montaj.
7. **Kâr** = maliyet × kâr % (kuruşa yuvarlanır).
8. **Kalem net** = maliyet + kâr.

## Teklif hesabı
1. **Kalem toplamı** = Σ kalem net (kâr dahil, KDV hariç).
2. **İskonto** = kalem toplamı × iskonto % + iskonto tutarı; 0 ile kalem toplamı arasında sınırlanır. Nakliye ve ek maliyete uygulanmaz (S1).
3. **Nakliye**: teklif başına bir kez, kalem varsa; kâr ve fire eklenmez (S3).
4. **Ek maliyet**: teklif düzeyinde serbest satır, açıklamalı, eksi olabilir (S2).
5. **Ara toplam (KDV matrahı)** = kalem toplamı − iskonto + nakliye + ek maliyet.
6. **KDV** = ara toplam × KDV %, tek oran, varsayılan %20 (S6).
7. **Genel toplam** = ara toplam + KDV.

## Onaylanan kurallar (2026-12-10)
| # | Konu | Karar |
|---|---|---|
| S1 | İskonto yok. Nereye girsin? | Kâr eklendikten sonra, KDV'den önce; teklif toplamına % veya tutar |
| S2 | "Ek maliyet" kalemi yok | Teklif düzeyinde KDV hariç serbest satır |
| S3 | Nakliye kâra ve fireye tabi mi? | Hayır (bugünkü gibi) |
| S4 | Montaj kâra tabi mi? | Evet (bugünkü gibi) |
| S5 | Yuvarlama | Her satır kuruşa half-up; genel toplam kuruş |
| S6 | KDV oranı ürüne göre farklı olabilir mi? | Tek oran, ayarlardan (varsayılan %20) |

Golden testler: `mobile/test/golden/teklif_v1.json`.

## Golden testler
- Konum: `mobile/test/golden/` (JSON girdi → beklenen kuruş çıktıları). Aynı dosyalar ileride C#/Rust çekirdeğinde de çalıştırılır.
- Tüm fiyat ve ölçüler **TEMSİLİ** olarak işaretlenir; iş sahibi gerçek referans verdiğinde onlarla değiştirilir.
