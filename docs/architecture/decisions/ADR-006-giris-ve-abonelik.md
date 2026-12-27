# ADR-006: Giriş ve abonelik
Durum: Önerildi (sunucu seçimi iş sahibinin onayını bekliyor)

- Herkes kendi e-postası ve şifresiyle üye olur. Şifreyi yalnız Supabase Auth saklar (özet olarak).
- Yeni üye `bekliyor` başlar; yönetici aboneliği uygulamadaki Aboneler ekranından açar. Ödeme sistemi ileride aynı kaydı güncelleyebilir.
- `iptal` ve `iade` hemen kapatır; kalan süre kullanılmaz. Süresi dolan abonelik de kapanır. Cihazdaki teklifler silinmez.
- Uygulama durumu açılışta, öne gelince ve 15 dakikada bir sorar. İnternetsiz en çok 3 gün çalışır; cihaz saati geri alınırsa kilitlenir.
- Yetki veritabanında (RLS) denetlenir. Yönetici yalnız veritabanından eklenir.
- Aynı cihazdaki hesapların teklif ve fiyatları ayrı tutulur. Cihazda ilk giren hesap, girişten önceki verinin sahibi olur.
- Şifre, e-postaya gelen tek kullanımlık kodla yenilenir; öteki cihazlardaki oturumlar kapanır. Canlıda özel SMTP ve kurtarma şablonunda `{{ .Token }}` gerekir.
- Açık: iade tutarı kullanılan süre kesilerek otomatik ödenecek (iş sahibi isteği, 2026-12-27). İade şartları ve ödeme kuruluşu belli olunca ayrı ADR yazılır; tutar sunucuda hesaplanır.

Şema: `supabase/migrations/`, testi: `supabase/tests/abonelik_test.sql`.
