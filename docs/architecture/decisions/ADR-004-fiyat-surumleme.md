# ADR-004: Fiyat listesi sürümleme ve teklif anlık görüntüsü
Durum: Kabul, mobilde uygulandı

Sorun: teklif toplamı her açılışta güncel fiyatlarla yeniden hesaplanıyor; fiyat değişince eski teklifler değişiyor.

Karar: fiyat listeleri `price_list_version` olarak değişmez sürümler halinde tutulur. Teklif oluşturulurken fiyat listesi sürüm kimliği, hesap kuralı sürümü ve her satırın birim fiyat/tutarları teklife yazılır. Kaydedilmiş teklif yeniden hesaplanmaz; "güncel fiyatla yeniden hesapla" yeni bir revizyon üretir.

## Uygulama (mobil, 2026-12-10)
- `mobile/lib/domain/teklif_kaydi.dart`: `TeklifKaydi` kayıt anındaki fiyat ayarlarının tam kopyasını, fiyat sürüm numarasını, hesap kuralı sürümünü, kalemleri ve tüm tutarları saklar.
- Teklif ekranında "Kaydet" arşive ekler; arşivden "Revizyon aç" güncel fiyatlarla düzenlemeye açar ve kaydedince aynı numarayla `rev.N` oluşur.
- Fiyat sürümü panelde her kayıtta 1 artar. Sunucu tarafında `price_list_version` tablosu ileride.
- Test: `mobile/test/teklif_kaydi_test.dart`.
