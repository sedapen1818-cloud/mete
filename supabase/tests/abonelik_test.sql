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

SET ROLE authenticated;
SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.abonelikler) = 1, 'üye yalnız kendi satırını görür';
  ASSERT (SELECT ad FROM public.abonelikler) = 'Usta A', 'ad';
  ASSERT (SELECT durum = 'bekliyor' AND NOT yonetici FROM public.abonelik_durumum()), 'yeni üye bekler';
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem('00000000-0000-0000-0000-000000000002','yil')$q$);
  PERFORM public.reddedilir($q$INSERT INTO public.abonelikler(kullanici_id,eposta) VALUES (gen_random_uuid(),'x')$q$);
  PERFORM public.reddedilir($q$DELETE FROM public.abonelikler$q$);
  PERFORM public.reddedilir($q$UPDATE public.abonelikler SET eposta='x'$q$);
  PERFORM public.reddedilir($q$SELECT * FROM private.yoneticiler$q$);
  PERFORM public.reddedilir($q$INSERT INTO private.yoneticiler VALUES ('00000000-0000-0000-0000-000000000002')$q$);
  PERFORM public.reddedilir($q$SELECT * FROM private.abonelik_gecmisi$q$);
  UPDATE public.abonelikler SET durum='aktif', bitis=now()+interval '9 years';
  ASSERT NOT FOUND, 'üye kendi aboneliğini açamaz';
END $$;

SET request.uid = '00000000-0000-0000-0000-000000000001';
DO $$
DECLARE a uuid := '00000000-0000-0000-0000-000000000002';
BEGIN
  ASSERT (SELECT count(*) FROM public.abonelikler) = 3, 'yönetici herkesi görür';
  ASSERT (SELECT yonetici FROM public.abonelik_durumum()), 'yönetici';
  PERFORM public.abonelik_islem(a, 'yil');
  ASSERT (SELECT durum = 'aktif' AND bitis = now() + interval '1 year' FROM public.abonelikler WHERE kullanici_id = a), 'yıl';
  PERFORM public.abonelik_islem(a, 'ay');
  ASSERT (SELECT bitis = now() + interval '1 year' + interval '1 month' FROM public.abonelikler WHERE kullanici_id = a), 'süreye eklenir';
  PERFORM public.abonelik_islem(a, 'iade');
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem('00000000-0000-0000-0000-000000000002','sil')$q$);
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem(gen_random_uuid(),'yil')$q$);
END $$;

SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN ASSERT (SELECT durum FROM public.abonelik_durumum()) = 'iade', 'iade hemen kapatır'; END $$;

SET request.uid = '00000000-0000-0000-0000-000000000001';
DO $$ BEGIN
  PERFORM public.abonelik_islem('00000000-0000-0000-0000-000000000002', 'ay');
  ASSERT (SELECT bitis = now() + interval '1 month' FROM public.abonelikler WHERE eposta = 'a@ornek.test'), 'iade edilen süre geri gelmez';
  UPDATE public.abonelikler SET bitis = now() - interval '1 second' WHERE eposta = 'a@ornek.test';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN ASSERT (SELECT durum FROM public.abonelik_durumum()) = 'bitti', 'süre dolunca kapanır'; END $$;

RESET request.uid; SET ROLE anon;
DO $$ BEGIN
  PERFORM public.reddedilir('SELECT * FROM public.abonelikler');
  PERFORM public.reddedilir('SELECT * FROM public.abonelik_durumum()');
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem(gen_random_uuid(),'yil')$q$);
END $$;
RESET ROLE;
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM private.abonelik_gecmisi) = 5, 'her değişiklik kaydedilir';
END $$;
\echo ABONELIK TESTLERI GECTI
