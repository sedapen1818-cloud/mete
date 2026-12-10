# Test stratejisi

| Katman | Araç | Kapsam |
|---|---|---|
| Hesap birim/golden | `flutter test` (ileride xUnit/cargo) | Her ürün ailesi, yuvarlama, fire, iskonto, KDV sırası |
| Fiyat sürümleme | birim | Fiyat değişince kayıtlı teklif değişmez |
| Widget | `flutter test` | Ölçü girişi, teklif ekranı |
| API | xUnit + WebApplicationFactory + Testcontainers PG | Sözleşme (OpenAPI), yetki, tenant ayrımı |
| Yetki | API testi | A firmasının kullanıcısı B'nin teklif/fiyatına erişemez (403/404) |
| Senkron | birim + entegrasyon | Veri kaybı, tekrar kayıt, çakışma |
| Çizim | birim | Ölçü çizgisi değerleri = model mm |

Kurallar: test verileri TEMSİLİ işaretli; gerçek müşteri verisi kullanılmaz; CI'da `flutter analyze`, `flutter test`, `dotnet build` (ileride `dotnet test`) yeşil olmadan merge yok.
