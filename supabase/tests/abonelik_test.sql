-- Boş bir yerel PostgreSQL'de çalışır; Supabase'in auth şemasını taklit eder.
-- Kullanım: psql -v ON_ERROR_STOP=1 -f supabase/tests/abonelik_test.sql
CREATE ROLE anon; CREATE ROLE authenticated;
CREATE SCHEMA auth;
GRANT USAGE ON SCHEMA auth, public TO anon, authenticated;
CREATE TABLE auth.users (id uuid PRIMARY KEY, email text, raw_user_meta_data jsonb, phone text UNIQUE, phone_confirmed_at timestamptz);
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

INSERT INTO auth.users VALUES
  ('00000000-0000-0000-0000-000000000004', 'A+iki@ornek.test', NULL),
  ('00000000-0000-0000-0000-000000000005', 'd@ornek.test', NULL),
  ('00000000-0000-0000-0000-000000000006', 'e@ornek.test', NULL),
  ('00000000-0000-0000-0000-000000000007', 'f@ornek.test', NULL);
UPDATE auth.users SET phone = '90555000000' || right(id::text, 1), phone_confirmed_at = now()
WHERE right(id::text, 1) IN ('4','5','6');
-- Kod girilmeden numara yazılmış olsa da onaylı sayılmaz.
UPDATE auth.users SET phone = '905550000002' WHERE id = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN
  ASSERT private.sade_eposta(' U.sta+x@GMail.com') = 'usta@gmail.com', 'gmail';
  ASSERT private.sade_eposta('u.sta+x@ornek.test') = 'u.sta@ornek.test', 'öteki';
END $$;
SET request.headers = '{"cf-connecting-ip":"192.0.2.1"}';

SET ROLE authenticated;
SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM public.abonelikler) = 1, 'üye yalnız kendi satırını görür';
  ASSERT (SELECT ad FROM public.abonelikler) = 'Usta A', 'ad';
  ASSERT (SELECT durum = 'bekliyor' AND NOT acik FROM public.abonelik_durumum()), 'deneme girişte başlar';
  PERFORM public.reddedilir($q$SELECT public.deneme_baslat('kisa')$q$);
  PERFORM public.deneme_baslat('cihaz-a-0123456789');
  ASSERT (SELECT durum = 'bekliyor' AND telefon_gerekli AND NOT deneme_red FROM public.abonelik_durumum()), 'önce telefon';
  PERFORM public.reddedilir($q$SELECT private.telefon_onayli('00000000-0000-0000-0000-000000000006')$q$);
END $$;
RESET ROLE;
UPDATE auth.users SET phone_confirmed_at = now() WHERE id = '00000000-0000-0000-0000-000000000002';
SET ROLE authenticated;
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-a-0123456789');
  PERFORM public.deneme_baslat('cihaz-a2-0123456789');
  ASSERT (SELECT durum = 'deneme' AND acik AND NOT deneme_red AND NOT yonetici AND bitis = now() + interval '5 days' FROM public.abonelik_durumum()), 'deneme';
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem('00000000-0000-0000-0000-000000000002','yil',0)$q$);
  PERFORM public.reddedilir($q$INSERT INTO public.odemeler(kullanici_id,tutar,baslangic,bitis) VALUES ('00000000-0000-0000-0000-000000000002',1,now(),now()+interval '1 day')$q$);
  PERFORM public.reddedilir($q$INSERT INTO public.abonelikler(kullanici_id,eposta) VALUES (gen_random_uuid(),'x')$q$);
  PERFORM public.reddedilir($q$DELETE FROM public.abonelikler$q$);
  PERFORM public.reddedilir($q$UPDATE public.abonelikler SET eposta='x'$q$);
  PERFORM public.reddedilir($q$SELECT * FROM private.yoneticiler$q$);
  PERFORM public.reddedilir($q$UPDATE private.ayarlar SET deneme_gun = 365$q$);
  PERFORM public.reddedilir($q$SELECT * FROM private.deneme_izi$q$);
  PERFORM public.reddedilir($q$SELECT private.ozetle('x')$q$);
  PERFORM public.reddedilir($q$UPDATE public.abonelikler SET deneme_red=false$q$);
  PERFORM public.reddedilir($q$INSERT INTO private.yoneticiler VALUES ('00000000-0000-0000-0000-000000000002')$q$);
  PERFORM public.reddedilir($q$SELECT * FROM private.abonelik_gecmisi$q$);
  UPDATE public.abonelikler SET durum='aktif', bitis=now()+interval '9 years';
  ASSERT NOT FOUND, 'üye kendi aboneliğini açamaz';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000004';
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-c-0123456789');
  ASSERT (SELECT durum = 'bekliyor' AND NOT acik AND deneme_red FROM public.abonelik_durumum()), 'aynı e-posta kutusu ikinci deneme alamaz';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000005';
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-a2-0123456789');
  ASSERT (SELECT NOT acik AND deneme_red FROM public.abonelik_durumum()), 'kullanılmış cihaz ikinci deneme alamaz';
  PERFORM public.deneme_baslat('cihaz-yeni-0123456789');
  ASSERT (SELECT NOT acik FROM public.abonelik_durumum()), 'ret kalıcıdır';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000006';
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-e-0123456789');
  ASSERT (SELECT acik FROM public.abonelik_durumum()), 'aynı internet engel değil';
  ASSERT (SELECT ayni_ip FROM public.abonelikler) = 1, 'ama yöneticiye bildirilir';
END $$;

SET request.uid = '00000000-0000-0000-0000-000000000001';
DO $$
DECLARE a uuid := '00000000-0000-0000-0000-000000000002'; b uuid := '00000000-0000-0000-0000-000000000003';
BEGIN
  ASSERT (SELECT count(*) FROM public.abonelikler) = 7, 'yönetici herkesi görür';
  ASSERT (SELECT yonetici AND acik FROM public.abonelik_durumum()), 'yönetici';
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L)', a, 'yil'));
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L,-1)', a, 'yil'));
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L)', a, 'iade'));
  PERFORM public.reddedilir(format('SELECT public.abonelik_islem(%L,%L)', a, 'sil'));
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem(gen_random_uuid(),'yil',0)$q$);
  PERFORM public.abonelik_islem(a, 'yil', 120000);
  ASSERT (SELECT bitis > now() + interval '4 days' + interval '1 year' FROM public.abonelikler WHERE kullanici_id = a), 'deneme süresi yanmaz';
  ASSERT public.abonelik_iade_kurus(a) = 120000, 'başlamamış dönem tam iade';
  PERFORM public.abonelik_islem(a, 'ay', 15000);
  ASSERT public.abonelik_iade_kurus(a) = 135000, 'iki ödeme';
  PERFORM public.abonelik_islem(a, 'iptal');
  PERFORM public.abonelik_islem(b, 'yil', 0);
  PERFORM public.abonelik_islem('00000000-0000-0000-0000-000000000005', 'ay', 15000);
  ASSERT (SELECT durum = 'aktif' FROM public.abonelikler WHERE eposta = 'd@ornek.test'), 'denemesi reddedilen ödeyince açılır';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000002';
DO $$ BEGIN
  ASSERT (SELECT durum = 'iptal' AND acik FROM public.abonelik_durumum()), 'iptal dönem sonuna kadar açık';
  ASSERT public.abonelik_iade_kurus('00000000-0000-0000-0000-000000000003') = 0, 'başkasının ödemesi görünmez';
  ASSERT (SELECT count(*) FROM public.odemeler) = 2, 'yalnız kendi ödemeleri';
END $$;

-- Eski hesabı bırakan numara yeni hesapta ikinci deneme alamaz; kullanılmış
-- cihaza SMS istenmeden ret verilir.
RESET ROLE;
UPDATE auth.users SET phone = NULL, phone_confirmed_at = NULL WHERE id = '00000000-0000-0000-0000-000000000006';
UPDATE auth.users SET phone = '905550000006', phone_confirmed_at = now() WHERE id = '00000000-0000-0000-0000-000000000007';
INSERT INTO auth.users VALUES ('00000000-0000-0000-0000-000000000008', 'g@ornek.test', NULL);
SET ROLE authenticated;
SET request.uid = '00000000-0000-0000-0000-000000000007';
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-f-0123456789');
  ASSERT (SELECT NOT acik AND deneme_red FROM public.abonelik_durumum()), 'aynı telefon ikinci deneme alamaz';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000008';
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-e-0123456789');
  ASSERT (SELECT deneme_red AND NOT telefon_gerekli FROM public.abonelik_durumum()), 'kullanılmış cihaza SMS yok';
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
  PERFORM public.reddedilir($q$SELECT public.deneme_baslat('cihaz-x-0123456789')$q$);
  PERFORM public.reddedilir('SELECT * FROM public.abonelik_durumum()');
  PERFORM public.reddedilir('SELECT public.abonelik_iade_kurus(gen_random_uuid())');
  PERFORM public.reddedilir($q$SELECT public.abonelik_islem(gen_random_uuid(),'yil',0)$q$);
END $$;
RESET ROLE;
DO $$ BEGIN
  ASSERT (SELECT count(*) FROM private.abonelik_gecmisi) = 15, 'her değişiklik kaydedilir';
END $$;


-- SMS kapalıyken telefon istenmez; cihaz ve e-posta engeli sürer.
RESET ROLE;
\ir ../migrations/20261227230000_sms_kapali.sql
INSERT INTO auth.users VALUES
  ('00000000-0000-0000-0000-000000000108', 'g@ornek.test', NULL),
  ('00000000-0000-0000-0000-000000000109', 'h@ornek.test', NULL),
  ('00000000-0000-0000-0000-000000000110', 'g+iki@ornek.test', NULL);
SET ROLE authenticated;
SET request.uid = '00000000-0000-0000-0000-000000000108';
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-g-0123456789');
  ASSERT (SELECT durum = 'deneme' AND acik AND NOT telefon_gerekli FROM public.abonelik_durumum()), 'telefonsuz deneme';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000109';
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-g-0123456789');
  ASSERT (SELECT deneme_red AND NOT acik FROM public.abonelik_durumum()), 'aynı cihaz';
END $$;
SET request.uid = '00000000-0000-0000-0000-000000000110';
DO $$ BEGIN
  PERFORM public.deneme_baslat('cihaz-h-0123456789');
  ASSERT (SELECT deneme_red AND NOT acik FROM public.abonelik_durumum()), 'aynı e-posta kutusu';
END $$;
RESET ROLE;
\echo ABONELIK TESTLERI GECTI
