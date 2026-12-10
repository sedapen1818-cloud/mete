# Hesap spesifikasyonu

Durum: **Taslak — iş sahibi onayı bekleniyor.** Bu belge mevcut Dart koddaki (`mobile/lib/domain/hesap.dart`) davranışı kayda geçirir ve önerilen değişiklikleri işaretler.

## Birimler
- Ölçü: tam sayı mm. m = mm / 1000; m² = en_mm × boy_mm / 1.000.000.
- Para: tam sayı **kuruş** (bugün). Ara çarpımlar bugün `double` ile yapılıp `round()` ile kuruşa yuvarlanıyor. **Öneri:** Decimal (ADR-003), yuvarlama yalnız aşağıdaki noktalarda, "yarım yukarı" (half-up).
- Tutarlar KDV hariç saklanır; para birimi ayarlardan.

## Kalem (poz) hesabı — mevcut sıra
1. **Malzeme** = profil + cam (+ ek ürünler: sineklik, kepenk, zip...).
   - Alüminyum: profil metre × kg/m × alüminyum kg fiyatı; Excel kesim programı varsa kesim listesindeki toplam kg × kg fiyatı.
   - PVC: mtül × mtül fiyatı.
   - Cam: m² × cam m² fiyatı × cam tipi katsayısı × (1 + cam firesi %).
   - Her bileşen kuruşa yuvarlanır.
2. **Aksesuar** (ürüne göre).
3. **Fire** = malzeme × fire % (kuruşa yuvarlanır). Not: cam firesi ayrıca 1. adımda eklenir; fire % aksesuara uygulanmaz.
4. **İşçilik** = alan m² × işçilik m² fiyatı (doğrusal ürünlerde metre).
5. **Montaj** = montaj adet fiyatı × adet.
6. **Maliyet** = malzeme + aksesuar + fire + işçilik + montaj.
7. **Kâr** = maliyet × kâr % (kuruşa yuvarlanır).
8. **Kalem net** = maliyet + kâr.

## Teklif hesabı — mevcut sıra
1. **Ara toplam** = Σ kalem net + nakliye (teklif başına bir kez, kalem varsa).
2. **KDV** = ara toplam × KDV % (kuruşa yuvarlanır).
3. **Genel toplam** = ara toplam + KDV.

## Eksik / onay gereken kurallar
| # | Soru | Önerilen varsayılan |
|---|---|---|
| S1 | İskonto yok. Nereye girsin? | Kâr eklendikten sonra, KDV'den önce; teklif toplamına % veya tutar |
| S2 | "Ek maliyet" kalemi yok | Teklif düzeyinde KDV hariç serbest satır |
| S3 | Nakliye kâra ve fireye tabi mi? | Hayır (bugünkü gibi) |
| S4 | Montaj kâra tabi mi? | Evet (bugünkü gibi) |
| S5 | Yuvarlama | Her satır kuruşa half-up; genel toplam kuruş |
| S6 | KDV oranı ürüne göre farklı olabilir mi? | Tek oran, ayarlardan (varsayılan %20) |

Onaylanınca bu tablo kurala dönüşür ve golden testlere bağlanır.

## Golden testler
- Konum: `mobile/test/golden/` (JSON girdi → beklenen kuruş çıktıları). Aynı dosyalar ileride C#/Rust çekirdeğinde de çalıştırılır.
- Tüm fiyat ve ölçüler **TEMSİLİ** olarak işaretlenir; iş sahibi gerçek referans verdiğinde onlarla değiştirilir.
