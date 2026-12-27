-- İş sahibi kararı (2026-12-27): şimdilik SMS yok. Deneme cihaz ve onaylı
-- e-posta kutusu başına bir kez verilir. SMS bağlanınca true yapılır.
UPDATE private.ayarlar SET telefon_sart = false;
ALTER TABLE private.ayarlar ALTER COLUMN telefon_sart SET DEFAULT false;
