# ADR-005: Offline veri ve senkron
Durum: Önerildi

Cihazda SQLite (drift), değişiklikler outbox tablosunda. Kimlikler UUIDv7 (cihazda üretilir, tekrar kayıt olmaz). Çakışma `row_version` ile tespit edilir; teklif ve fiyat çakışmaları otomatik birleştirilmez, kullanıcıya gösterilir. Test: veri kaybı, tekrar gönderim, eşzamanlı düzenleme senaryoları.
