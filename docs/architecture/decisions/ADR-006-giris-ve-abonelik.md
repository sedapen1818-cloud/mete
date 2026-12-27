# ADR-006: Giriş ve abonelik
Durum: Önerildi (sunucu seçimi iş sahibinin onayını bekliyor)

- Herkes kendi e-postası ve şifresiyle üye olur. Şifreyi yalnız Supabase Auth saklar (özet olarak).
- Yeni üye 14 gün ücretsiz denemeyle başlar (`private.ayarlar.deneme_gun`). Sonrasını yönetici, aldığı ödemeyi yazarak uygulamadaki Aboneler ekranından açar.
- `iptal`: ödenen dönemin sonuna kadar kullanılır, sonra kapanır. `iade`: hemen kapanır. Cihazdaki teklifler silinmez.
- Otomatik para iadesi yok (iş sahibi kararı, 2026-12-27). Gereken durumda yönetici elle öder; ekran kalan tutarı gösterir: ödeme × kalan gün / toplam gün, başlanan gün kullanılmış sayılır, kuruşa yuvarlanır. Sözleşme metnine satıştan önce avukat bakacak.
- Uygulama durumu açılışta, öne gelince ve 15 dakikada bir sorar. İnternetsiz en çok 3 gün çalışır; cihaz saati geri alınırsa kilitlenir.
- Yetki veritabanında (RLS) denetlenir. Yönetici yalnız veritabanından eklenir.
- Aynı cihazdaki hesapların teklif ve fiyatları ayrı tutulur. Cihazda ilk giren hesap, girişten önceki verinin sahibi olur.
- Şifre, e-postaya gelen tek kullanımlık kodla yenilenir; öteki cihazlardaki oturumlar kapanır. Canlıda özel SMTP ve kurtarma şablonunda `{{ .Token }}` gerekir.

Şema: `supabase/migrations/`, testi: `supabase/tests/abonelik_test.sql`.
