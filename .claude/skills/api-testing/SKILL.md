---
name: api-testing
description: API uç noktalarını sözleşme, yetki ve tenant ayrımı açısından test et. Backend değişikliğinde kullan.
---

# api-testing

1. Uç nokta /api/v1 altında ve OpenAPI'de tanımlı mı?
2. Kimliksiz istek 401, yetkisiz rol 403, başka firmanın kaynağı 404/403 dönüyor mu? Her biri için test olmalı.
3. Doğrulama hataları ayrıntı sızdırmadan 400.
4. `dotnet test` (proje varsa) çalıştır; yerelde canlı DB kullanılmaz, Testcontainers veya yerel docker DB.
5. Sonuçları komut ve çıktı özetiyle raporla.
