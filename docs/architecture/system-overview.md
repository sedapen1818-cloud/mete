# Sistem genel bakışı

```
Flutter (Android/iOS/Windows/Web)        Next.js yönetim paneli (admin/)
  - SQLite (offline, drift)                - fiyat listesi, katalog, kullanıcı
  - hesap çekirdeği                        - hesap yapmaz; API'den alır
        \                                     /
         ------- REST /api/v1 (OpenAPI) -------
               ASP.NET Core .NET 10
               - JWT + refresh, RBAC, firma ayrımı (RLS)
               - hesap çekirdeği (aynı kurallar, aynı golden testler)
               PostgreSQL 16+ (numeric para, sürümlü fiyat listesi)
               Python servisi (yalnız görüntü işleme gerekirse, izole)
```

## Bugünkü durum (2026-12-10)
- Uygulama mantığının tamamı Flutter'da; veriler cihazda `shared_preferences`.
- Backend yalnız `/health`. `0001_cekirdek.sql` çok kiracılı şema taslağı, henüz kullanılmıyor.
- Next.js, SQLite, Rust, Python, AR yok.

## Kararlar
`decisions/` altındaki ADR'lere bakın.
