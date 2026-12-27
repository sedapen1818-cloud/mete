# Veri modeli

Kaynak şema: `backend/db/migrations/0001_cekirdek.sql` (users, tenants, üyelik, RLS için `app.current_tenant_id()`).

## Eklenecek ana varlıklar
- **price_list / price_list_version** — değişmez sürümler; yayınlanan sürüm düzenlenmez (ADR-004).
- **catalog_item** — profil, cam, aksesuar, motor; ölçüler mm, ağırlık kg/m, kaynak (marka kataloğu / firma Excel'i).
- **customer, project** — tenant_id zorunlu, KVKK için saklama süresi.
- **quote / quote_revision / quote_line** — revizyon başına fiyat listesi sürümü, hesap kural sürümü, satır anlık görüntüsü, para birimi, durum (taslak/gönderildi/onaylandı).
- **measurement** — kaynak (manuel/AR/foto), güven puanı, onaylayan kullanıcı ve zaman.
- **odemeler** — abonelik ödemesi, kapsadığı dönem ve varsa iade tutarı.
- **abonelikler** — kullanıcı başına tek kayıt: durum, bitiş (ADR-006, `supabase/migrations/`).
- **audit_log** — fiyat ve yetki değişiklikleri.

Kurallar: tüm iş tablolarında `tenant_id`, `row_version`, `created_at/updated_at`; para `numeric(18,4)` + `currency`; ölçü `integer` mm.
