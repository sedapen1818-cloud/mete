---
name: database-review
description: Migration ve şema değişikliklerini incele. Yeni migration yazıldığında kullan; migration çalıştırmaz.
---

# database-review

1. Migration yıkıcı mı (DROP, veri kaybı, NOT NULL ekleme)? Yıkıcıysa iş sahibi onayı + yedek planı gerekir.
2. Her iş tablosunda tenant_id, row_version, zaman damgaları ve RLS politikası var mı?
3. Para `numeric`, ölçü `integer` mm mi?
4. Gerekli indeksler (tenant_id + sık sorgu alanları).
5. Geri alma (down) yolu tanımlı mı?
6. Migration'ı çalıştırma; yalnızca rapor ver.
