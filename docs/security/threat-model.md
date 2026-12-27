# Tehdit modeli (ilk sürüm)

Esas: OWASP ASVS (API/panel), OWASP MASVS (mobil), KVKK.

| Varlık | Tehdit | Kontrol | Durum |
|---|---|---|---|
| Müşteri ve teklif verisi (cihaz) | Kayıp/çalınan telefon | Şifreli depolama (secure storage / şifreli SQLite) | Eksik |
| Teklif ve fiyatlar (sunucu) | Başka firmanın verisine erişim | JWT + RBAC + PG RLS (tenant_id) + yetki testleri | Eksik |
| Fiyat listeleri | Yetkisiz değişiklik | Rol bazlı yazma, değişiklik denetim kaydı, sürümleme | Eksik |
| API | Brute force, kötüye kullanım | Rate limiting, kilitleme, güvenli hata mesajları | Eksik |
| Panel | XSS, CSRF | React kaçışlama, CSP, SameSite çerez, CSRF token | Eksik |
| Dosya yükleme (Excel katalog, foto) | Zararlı dosya | Tür/boyut kontrolü, ayrı depolama, işleme izolasyonu | Eksik |
| Kamera görüntüsü | İzinsiz kayıt | Açık izin, varsayılan kaydetmeme | Kısmi |
| Gizli bilgiler | Repoya sızma | `.gitignore`, `.env.example`, CI gizli değişkenleri | Kısmi |
| Bağımlılıklar | Tedarik zinciri | Dependabot, sürüm sabitleme | Eksik |
| Yedek | Veri kaybı | Günlük yedek, aylık geri yükleme denemesi | Eksik |
| Çalışma ortamı | .NET 8 desteği bitti | .NET 10 (ADR-001) | Bu PR |
| Uygulamaya giriş | Aboneliği olmayanın kullanması | Kişisel hesap, sunucudan abonelik kontrolü, iptal/iade kilidi (ADR-006) | Veritabanı kuruldu, uygulama yayında değil |
| Abonelik kaydı | Üyenin kendi aboneliğini açması | RLS + sütun yetkisi, yönetici listesi API'ye kapalı, denetim kaydı, SQL testi | Veritabanı kuruldu, uygulama yayında değil |
| Oturum jetonu (cihaz) | Cihazı ele geçirenin okuması | Şifreli depolama; iş sahibi kararıyla en sona bırakıldı | Eksik |
| Uygulama kodu | Değiştirilmiş uygulamayla kilidi atlama | Hesap ve veriler sunucuya taşınınca kapanır | Kabul edildi (şimdilik) |
