# ADR-004: Fiyat listesi sürümleme ve teklif anlık görüntüsü
Durum: Kabul

Sorun: teklif toplamı her açılışta güncel fiyatlarla yeniden hesaplanıyor; fiyat değişince eski teklifler değişiyor.

Karar: fiyat listeleri `price_list_version` olarak değişmez sürümler halinde tutulur. Teklif oluşturulurken fiyat listesi sürüm kimliği, hesap kuralı sürümü ve her satırın birim fiyat/tutarları teklife yazılır. Kaydedilmiş teklif yeniden hesaplanmaz; "güncel fiyatla yeniden hesapla" yeni bir revizyon üretir.
