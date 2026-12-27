# ADR-006: Giriş ve abonelik
Durum: Önerildi (sunucu seçimi iş sahibinin onayını bekliyor)

- Herkes kendi e-postası ve şifresiyle üye olur. Şifreyi yalnız Supabase Auth saklar (özet olarak).
- Yeni üye 5 gün ücretsiz denemeyle başlar (`private.ayarlar.deneme_gun`). Deneme SMS koduyla doğrulanan telefon, cihaz ve e-posta kutusu başına bir kez verilir (iş sahibi kararı: SMS + cihaz, kart istenmez); ödeyen yine abone olabilir. IP engellemez, yalnız yöneticiye uyarı verir (aynı ağı farklı ustalar kullanır). Deneme izleri yalnız tuzlu özet olarak durur; telefon numarası hesapta tutulur. Sınır: Android dışında uygulama verisi silinirse cihaz yeni görünür; e-posta onayı canlıda açık olmalı. Supabase'de telefon onayı açık olmalı, SMS hız sınırı ve CAPTCHA ayarlanmalı; yerli SMS firması Send SMS hook ile bağlanır. Cihaz kimliği KVKK metninde ve mağaza beyanında belirtilir. Sonrasını yönetici, aldığı ödemeyi yazarak uygulamadaki Aboneler ekranından açar.
- `iptal`: ödenen dönemin sonuna kadar kullanılır, sonra kapanır. `iade`: hemen kapanır. Cihazdaki teklifler silinmez.
- Otomatik para iadesi yok (iş sahibi kararı, 2026-12-27). Gereken durumda yönetici elle öder; ekran kalan tutarı gösterir: ödeme × kalan gün / toplam gün, başlanan gün kullanılmış sayılır, kuruşa yuvarlanır. Sözleşme metnine satıştan önce avukat bakacak.
- Uygulama durumu açılışta, öne gelince ve 15 dakikada bir sorar. İnternetsiz en çok 3 gün çalışır; cihaz saati geri alınırsa kilitlenir.
- Yetki veritabanında (RLS) denetlenir. Yönetici yalnız veritabanından eklenir.
- Aynı cihazdaki hesapların teklif ve fiyatları ayrı tutulur. Cihazda ilk giren hesap, girişten önceki verinin sahibi olur.
- Şifre, e-postaya gelen tek kullanımlık kodla yenilenir; öteki cihazlardaki oturumlar kapanır. Canlıda özel SMTP ve kurtarma şablonunda `{{ .Token }}` gerekir.

Şema: `supabase/migrations/`, testi: `supabase/tests/abonelik_test.sql`.
