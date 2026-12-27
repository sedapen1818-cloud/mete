# ADR-007: Karttan otomatik abonelik ödemesi
Durum: Önerildi (iş sahibi otomatik ödeme istedi, 2026-12-27; ödeme kuruluşu ve sunucu seçimi bekleniyor)

Öneri: iyzico Abonelik.
- Dönemsel çekimi, kart saklamayı ve deneme süresini iyzico yürütür. PayTR'de kayıtlı kartla her çekimi bizim başlatmamız ve Non3D izni almamız gerekir.
- Kart bilgisi uygulamaya ve sunucumuza girmez; iyzico'nun hazır ödeme formu kullanılır.
- Akış: web'de ödeme formu → iyzico `subscription.order.success` bildirimi → sunucu imzayı (`X-IYZ-SIGNATURE-V3`) doğrular → `odemeler` satırı ve `abonelikler.bitis`. Aynı `orderReferenceCode` ikinci kez işlenmez. Bildirime tek başına güvenilmez, abonelik iyzico'dan sorgulanır.
- `subscription.order.failure`: dönem sonunda uygulama kapanır; kullanıcı kartını günceller.
- İptal iyzico'da yenilemeyi durdurur, erişim dönem sonuna kadar sürer. İade ADR-006'daki gibi elle.
- Satış web sayfasında yapılır, uygulamada yalnız giriş olur: Google Play'de uygulama içinden başka ödeme sayfasına bağlantı vermek kısıtlı. Türkiye için 31 Aralık 2026'ya kadar kural değişikliği duyuruldu; yayından önce Google ve Apple kuralları yeniden kontrol edilir.

Kaynak: docs.iyzico.com/en/products/subscription, docs.iyzico.com/en/advanced/webhook, dev.paytr.com (kayıtlı kart), support.google.com/googleplay/android-developer/answer/10281818.
