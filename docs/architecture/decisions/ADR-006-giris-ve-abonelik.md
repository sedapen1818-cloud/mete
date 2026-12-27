# ADR-006: Giriş ve abonelik
Durum: Kabul edildi (iş sahibi Supabase'i seçti, 2026-12-27)

- Herkes kendi e-postası ve şifresiyle üye olur. Şifreyi yalnız Supabase Auth saklar (özet olarak).
- Yeni üye 5 gün ücretsiz denemeyle başlar (`private.ayarlar.deneme_gun`). Deneme SMS koduyla doğrulanan telefon, cihaz ve e-posta kutusu başına bir kez verilir (kart istenmez); ödeyen yine abone olabilir. IP engellemez, yalnız yöneticiye uyarı verir (aynı ağı farklı ustalar kullanır). Deneme izleri yalnız tuzlu özet olarak durur; telefon numarası hesapta tutulur. Sınır: Android dışında uygulama verisi silinirse cihaz yeni görünür; e-posta onayı canlıda açık olmalı. Supabase'de telefon onayı açık olmalı, SMS hız sınırı ve CAPTCHA ayarlanmalı; yerli SMS firması Send SMS hook ile bağlanır. Cihaz kimliği KVKK metninde ve mağaza beyanında belirtilir. Sonrasını yönetici, aldığı ödemeyi yazarak uygulamadaki Aboneler ekranından açar.
- **SMS şimdilik kapalı** (iş sahibi kararı, 2026-12-27; `private.ayarlar.telefon_sart = false`): deneme yalnız cihaz ve onaylı e-posta kutusuyla sınırlanır. Yeni e-posta ve yeni cihazla ikinci deneme alınabilir; bu bilinen bir açıktır. SMS firması bağlanınca ayar `true` yapılır, telefon ekranı hazırdır.
- `iptal`: ödenen dönemin sonuna kadar kullanılır, sonra kapanır. `iade`: hemen kapanır. Cihazdaki teklifler silinmez.
- Otomatik para iadesi yok (iş sahibi kararı, 2026-12-27). Gereken durumda yönetici elle öder; ekran kalan tutarı gösterir: ödeme × kalan gün / toplam gün, başlanan gün kullanılmış sayılır, kuruşa yuvarlanır. Sözleşme metnine satıştan önce avukat bakacak.
- Uygulama durumu açılışta, öne gelince ve 15 dakikada bir sorar. İnternetsiz en çok 3 gün çalışır; cihaz saati geri alınırsa kilitlenir.
- Yetki veritabanında (RLS) denetlenir. Yönetici yalnız veritabanından eklenir.
- Aynı cihazdaki hesapların teklif ve fiyatları ayrı tutulur. Cihazda ilk giren hesap, girişten önceki verinin sahibi olur.
- Şifre, e-postaya gelen tek kullanımlık kodla yenilenir; öteki cihazlardaki oturumlar kapanır. Canlıda özel SMTP ve kurtarma şablonunda `{{ .Token }}` gerekir.
- Taşınabilirlik: uygulama Supabase paketine bağlı değildir, yalnız `mobile/lib/data/` altında REST ile konuşur; şema düz PostgreSQL'dir. Kullanıcılar ve şifre özetleri veritabanı yedeğiyle taşınabilir.
- Ücretsiz planda az kullanılan proje bir haftada durdurulabilir ve herkes en geç 3 günde kilitlenir; satıştan önce ücretli plana geçilir.
- Tarayıcı deneme linki girişsiz derlenir: `flutter build web --dart-define=GIRISSIZ=true`.

Şema: `supabase/migrations/`, testi: `supabase/tests/abonelik_test.sql`.
