-- Boş bir yerel PostgreSQL'de çalışır; Supabase'in auth şemasını taklit eder.
-- Kullanım: psql -v ON_ERROR_STOP=1 -f supabase/tests/abonelik_test.sql
CREATE ROLE anon; CREATE ROLE authenticated;
CREATE SCHEMA auth;
GRANT USAGE ON SCHEMA auth, public TO anon, authenticated;
CREATE TABLE auth.users (id uuid PRIMARY KEY, email text, raw_user_meta_data jsonb);
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS
  $$ SELECT nullif(current_setting('request.uid', true), '')::uuid $$;
-- Supabase varsayılanı: yeni tablolar ve fonksiyonlar rollere açık gelir.
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT EXECUTE ON FUNCTIONS TO anon, authenticated;

\ir ../migrations/20261227220000_abonelik.sql

INSERT INTO auth.users VALUES
  ('00000000-0000-0000-0000-000000000001', 'yonetici@ornek.test', '{"ad":"Yönetici"}'),
  ('00000000-0000-0000-0000-000000000002', 'a@ornek.test', '{"ad":" Usta A ","durum":"aktif"}'),
  ('00000000-0000-0000-0000-000000000003', 'b@ornek.test', NULL);
INSERT INTO private.yoneticiler VALUES ('00000000-0000-0000-0000-000000000001');

CREATE FUNCTION public.reddedilir(sorgu text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN EXECUTE sorgu; EXCEPTION WHEN insufficient_privilege OR invalid_parameter_value THEN RETURN; END;
  RAISE 'reddedilmeliydi: %', sorgu;
END $$;

UPDATE private.ayarlar SET deneme_gun = 0;
INSERT INTO auth.users VALUES ('00000000-0000-0000-0000-000000000004', 'c@ornek.test', NULL);
UPDATE private.ayarlar SET deneme_gun = 14;

SET ROLE authenticated;
SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.abonelikler) = 1, 'üye yalnız kendi satırını görür';
  ASSERT (SELECT ad FROM public.abonelikler) = 'Usta A', 'ad';
  ASSERT (SELECT durum = 'deneme' AND acik AND NOT yonetici AND bitis > now() + interval '13 days' FROM public.abonelik_durumum()), 'deneme';
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem('00000000-0000-0000-0000-000000000002','yil',0)$q$);
  PERFORM public.reddedilir($q$INSERT INTO public.odemeler(kullanici_id,tutar,baslangic,bitis) VALUES ('00000000-0000-0000-0000-000000000002',1,now(),now()+interval '1 day')$q$);
  PERFORM public.reddedilir($q$INSERT INTO public.abonelikler(kullanici_id,eposta) VALUES (gen_random_uuid(),'x')$q$);
  PERFORM public.reddedilir($q$DELETE FROM public.abonelikler$q$);
  PERFORM public.reddedilir($q$UPDATE public.abonelikler SET eposta='x'$q$);
  PERFORM public.reddedilir($q$SELECT * FROM private.yoneticiler$q$);
  PERFORM public.reddedilir($q$UPDATE private.ayarlar SET deneme_gun = 365$q$);
  PERFORM public.reddedilir($q$INSERT INTO private.yoneticiler VALUES ('00000000-0000-0000-0000-000000000002')$q$);
  PERFORM public.reddedilir($q$SELECT * FROM private.abonelik_gecmisi$q$);
  UPDATE public.abonelikler SET durum='aktif', bitis=now()+interval '9 years';
  ASSERT NOT FOUND, 'üye kendi aboneliğini açamaz';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000004';
DO $$ BEGIN ASSERT (SELECT durum = 'bekliyor' AND NOT acik FROM public.abonelik_durumum()), 'deneme kapalıysa bekler'; END $$;

SET request.uid = '00000000-0000-0000-0000-000000000001';
DO $$
DECLARE a uuid := '00000000-0000-0000-0000-000000000002'; b uuid := '00000000-0000-0000-0000-000000000003';
BEGIN
  ASSERT (SELECT count(*) FROM public.abonelikler) = 4, 'yönetici herkesi görür';
  ASSERT (SELECT yonetici AND acik FROM public.abonelik_durumum()), 'yönetici';
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L)', a, 'yil'));
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L,-1)', a, 'yil'));
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L)', a, 'iade'));
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L)', a, 'sil'));
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem(gen_random_uuid(),'yil',0)$q$);
  PERFORM public.abonelik_islem(a, 'yil', 120000);
  ASSERT (SELECT bitis > now() + interval '13 days' + interval '1 year' FROM public.abonelikler WHERE kullanici_id = a), 'deneme süresi yanmaz';
  ASSERT public.abonelik_iade_kurus(a) = 120000, 'başlamamış dönem tam iade';
  PERFORM public.abonelik_islem(a, 'ay', 15000);
  ASSERT public.abonelik_iade_kurus(a) = 135000, 'iki ödeme';
  PERFORM public.abonelik_islem(a, 'iptal');
  PERFORM public.abonelik_islem(b, 'yil', 0);
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN
  ASSERT (SELECT durum = 'iptal' AND acik FROM public.abonelik_durumum()), 'iptal dönem sonuna kadar açık';
  ASSERT public.abonelik_iade_kurus('00000000-0000-0000-0000-000000000003') = 0, 'başkasının ödemesi görünmez';
  ASSERT (SELECT count(*) FROM public.odemeler) = 2, 'yalnız kendi ödemeleri';
END $$;

-- 1.200 TL, 365 günün 90'ı dolmuş, 91. gün başlamış: 274/365 iade.
RESET ROLE;
DELETE FROM public.odemeler WHERE tutar = 150;
UPDATE public.odemeler SET baslangic = now() - interval '90 days 1 hour', bitis = now() + interval '275 days' - interval '1 hour' WHERE tutar = 1200;
SET ROLE authenticated;
SET request.uid = '00000000-0000-0000-0000-000000000001';
DO $$
DECLARE a uuid := '00000000-0000-0000-0000-000000000002';
BEGIN
  ASSERT public.abonelik_iade_kurus(a) = 90082, 'kalan tutar: ' || public.abonelik_iade_kurus(a);
  ASSERT public.abonelik_islem(a, 'iade') = 90082, 'iade kaydı';
  ASSERT (SELECT iade_tutari FROM public.odemeler WHERE kullanici_id = a) = 900.82, 'iade tutarı saklanır';
  ASSERT public.abonelik_iade_kurus(a) = 0, 'iki kez iade edilmez';
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L)', a, 'iade'));
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN ASSERT (SELECT durum = 'iade' AND NOT acik FROM public.abonelik_durumum()), 'iade hemen kapatır'; END $$;

SET request.uid = '00000000-0000-0000-0000-000000000001';
DO $$ BEGIN
  PERFORM public.abonelik_islem('00000000-0000-0000-0000-000000000002', 'ay', 15000);
  ASSERT (SELECT bitis = now() + interval '1 month' FROM public.abonelikler WHERE eposta = 'a@ornek.test'), 'iade edilen süre geri gelmez';
  PERFORM public.abonelik_islem('00000000-0000-0000-0000-000000000002', 'iptal');
  UPDATE public.abonelikler SET bitis = now() - interval '1 second' WHERE eposta = 'a@ornek.test';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN ASSERT (SELECT durum = 'bitti' AND NOT acik FROM public.abonelik_durumum()), 'süre dolunca kapanır'; END $$;

RESET request.uid; SET ROLE anon;
DO $$ BEGIN
  PERFORM public.reddedilir('SELECT * FROM public.abonelikler');
  PERFORM public.reddedilir('SELECT * FROM public.odemeler');
  PERFORM public.reddedilir('SELECT * FROM public.abonelik_durumum()');
  PERFORM public.reddedilir('SELECT public.abonelik_iade_kurus(gen_random_uuid())');
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem(gen_random_uuid(),'yil',0)$q$);
END $$;
RESET ROLE;
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM private.abonelik_gecmisi) = 8, 'her değişiklik kaydedilir';
END $$;
\echo ABONELIK TESTLERI GECTI
