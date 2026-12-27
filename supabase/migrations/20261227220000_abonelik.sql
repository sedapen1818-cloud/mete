-- Abonelik: her kullanıcının kendi hesabı (auth.users) ve tek abonelik kaydı.
-- Şifreler yalnız Supabase Auth'ta özetlenmiş durur; bu şemada şifre yoktur.
-- Geri alma: dosya sonundaki not.

CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC;
GRANT USAGE ON SCHEMA private TO authenticated;

-- Yönetici listesi API'ye açık değildir; yalnız veritabanından elle eklenir.
CREATE TABLE private.yoneticiler (
  kullanici_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE private.yoneticiler ENABLE ROW LEVEL SECURITY;

CREATE FUNCTION private.yonetici_mi() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT EXISTS (SELECT 1 FROM private.yoneticiler WHERE kullanici_id = (SELECT auth.uid()))
$$;
REVOKE ALL ON FUNCTION private.yonetici_mi() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION private.yonetici_mi() TO authenticated;

-- Tek satırlık ayar. Deneme süresini değiştirmek yeni üyeleri etkiler; 0 ise
-- yeni üye yöneticinin açmasını bekler.
CREATE TABLE private.ayarlar (
  tek boolean PRIMARY KEY DEFAULT true CHECK (tek),
  deneme_gun integer NOT NULL DEFAULT 5 CHECK (deneme_gun BETWEEN 0 AND 365),
  telefon_sart boolean NOT NULL DEFAULT true,
  -- Cihaz, telefon, e-posta ve IP özetleri bununla tuzlanır; dışarıda eşleştirilemez.
  tuz text NOT NULL DEFAULT gen_random_uuid()::text || gen_random_uuid()::text
);
INSERT INTO private.ayarlar DEFAULT VALUES;
ALTER TABLE private.ayarlar ENABLE ROW LEVEL SECURITY;

-- Ücretsiz deneme bir kez verilir. Yalnız özet saklanır, kullanıcıya bağlanmaz;
-- hesabı silip yeniden üye olmak hakkı geri getirmez.
CREATE TABLE private.deneme_izi (
  tur text NOT NULL CHECK (tur IN ('cihaz','telefon','eposta')),
  ozet bytea NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tur, ozet)
);
ALTER TABLE private.deneme_izi ENABLE ROW LEVEL SECURITY;

-- IP engel değildir: aynı interneti (dükkân, mobil operatör) farklı ustalar
-- kullanır. Yalnız yöneticiye uyarı için 30 gün tutulur.
CREATE TABLE private.deneme_ip (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  ozet bytea NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX deneme_ip_ozet_idx ON private.deneme_ip (ozet, created_at);
ALTER TABLE private.deneme_ip ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.abonelikler (
  kullanici_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  eposta text NOT NULL,
  ad text NOT NULL DEFAULT '',
  durum text NOT NULL DEFAULT 'bekliyor' CHECK (durum IN ('bekliyor','deneme','aktif','iptal','iade')),
  bitis timestamptz,
  deneme_red boolean NOT NULL DEFAULT false,
  ayni_ip integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  row_version bigint NOT NULL DEFAULT 1 CHECK (row_version > 0),
  CHECK (durum IN ('bekliyor','iade') OR bitis IS NOT NULL)
);
CREATE INDEX abonelikler_created_idx ON public.abonelikler (created_at DESC);

-- Alınan her ödeme kendi dönemiyle durur; iade buradan hesaplanır.
CREATE TABLE public.odemeler (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  kullanici_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  tutar numeric(18,4) NOT NULL CHECK (tutar >= 0),
  currency char(3) NOT NULL DEFAULT 'TRY',
  baslangic timestamptz NOT NULL,
  bitis timestamptz NOT NULL CHECK (bitis > baslangic),
  iade_tutari numeric(18,4) CHECK (iade_tutari BETWEEN 0 AND tutar),
  iade_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK ((iade_tutari IS NULL) = (iade_at IS NULL))
);
CREATE INDEX odemeler_kullanici_idx ON public.odemeler (kullanici_id, bitis);

-- Denetim kaydı: kim, kimi, hangi duruma aldı. Kullanıcı silinse de kalır.
CREATE TABLE private.abonelik_gecmisi (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  kullanici_id uuid NOT NULL,
  yapan uuid,
  eski_durum text NOT NULL,
  yeni_durum text NOT NULL,
  eski_bitis timestamptz,
  yeni_bitis timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX abonelik_gecmisi_kullanici_idx ON private.abonelik_gecmisi (kullanici_id, created_at);
ALTER TABLE private.abonelik_gecmisi ENABLE ROW LEVEL SECURITY;

-- Yeni üye 'bekliyor' başlar; denemeyi ilk girişte deneme_baslat verir. Ad, kullanıcının yazdığı metindir:
-- yalnız gösterilir, yetki kararında kullanılmaz.
CREATE FUNCTION private.uye_eklendi() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  INSERT INTO public.abonelikler (kullanici_id, eposta, ad)
  VALUES (NEW.id, coalesce(NEW.email, ''), left(btrim(coalesce(NEW.raw_user_meta_data->>'ad', '')), 120));
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION private.uye_eklendi() FROM PUBLIC;
CREATE TRIGGER uye_eklendi AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION private.uye_eklendi();

CREATE FUNCTION private.abonelik_degisti() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  NEW.updated_at := now();
  NEW.row_version := OLD.row_version + 1;
  INSERT INTO private.abonelik_gecmisi (kullanici_id, yapan, eski_durum, yeni_durum, eski_bitis, yeni_bitis)
  VALUES (OLD.kullanici_id, auth.uid(), OLD.durum, NEW.durum, OLD.bitis, NEW.bitis);
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION private.abonelik_degisti() FROM PUBLIC;
CREATE TRIGGER abonelik_degisti BEFORE UPDATE ON public.abonelikler
  FOR EACH ROW EXECUTE FUNCTION private.abonelik_degisti();

-- Yetkiler: üye yalnız kendi satırını okur. Yazma yalnız yöneticinin.
ALTER TABLE public.abonelikler ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.abonelikler FROM anon, authenticated;
GRANT SELECT ON public.abonelikler TO authenticated;
GRANT UPDATE (durum, bitis) ON public.abonelikler TO authenticated;
CREATE POLICY oku ON public.abonelikler FOR SELECT TO authenticated
  USING (kullanici_id = (SELECT auth.uid()) OR (SELECT private.yonetici_mi()));
CREATE POLICY yonetici_yazar ON public.abonelikler FOR UPDATE TO authenticated
  USING ((SELECT private.yonetici_mi())) WITH CHECK ((SELECT private.yonetici_mi()));

ALTER TABLE public.odemeler ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.odemeler FROM anon, authenticated;
GRANT SELECT ON public.odemeler TO authenticated;
GRANT INSERT (kullanici_id, tutar, baslangic, bitis) ON public.odemeler TO authenticated;
GRANT UPDATE (iade_tutari, iade_at) ON public.odemeler TO authenticated;
CREATE POLICY oku ON public.odemeler FOR SELECT TO authenticated
  USING (kullanici_id = (SELECT auth.uid()) OR (SELECT private.yonetici_mi()));
CREATE POLICY yonetici_ekler ON public.odemeler FOR INSERT TO authenticated
  WITH CHECK ((SELECT private.yonetici_mi()));
CREATE POLICY yonetici_yazar ON public.odemeler FOR UPDATE TO authenticated
  USING ((SELECT private.yonetici_mi())) WITH CHECK ((SELECT private.yonetici_mi()));

-- Deneme için SMS koduyla doğrulanmış telefon gerekir. ÖNEMLİ: Supabase'de
-- telefon onayı (phone confirmations) açık olmalı; kapalıysa numara
-- doğrulanmadan onaylı yazılır.
CREATE FUNCTION private.telefon_onayli(p_kullanici uuid) RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT nullif(phone, '') FROM auth.users WHERE id = p_kullanici AND phone_confirmed_at IS NOT NULL
$$;
REVOKE ALL ON FUNCTION private.telefon_onayli(uuid) FROM PUBLIC;

-- Üyenin kendisi için: denemeden önce telefon doğrulaması istenecek mi?
CREATE FUNCTION private.telefon_gerekli() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT telefon_sart AND deneme_gun > 0 AND private.telefon_onayli(auth.uid()) IS NULL FROM private.ayarlar
$$;
REVOKE ALL ON FUNCTION private.telefon_gerekli() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION private.telefon_gerekli() TO authenticated;

-- Uygulamanın her açılışta sorduğu soru. Süre sunucu saatine göre ölçülür.
-- 'iptal' dönem sonuna kadar açık kalır; 'iade' hemen kapanır.
CREATE FUNCTION public.abonelik_durumum()
RETURNS TABLE (durum text, bitis timestamptz, acik boolean, yonetici boolean, deneme_red boolean, telefon_gerekli boolean)
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
  SELECT CASE WHEN a.durum IN ('deneme','aktif','iptal') AND a.bitis <= now() THEN 'bitti' ELSE a.durum END,
         a.bitis,
         private.yonetici_mi() OR (a.durum IN ('deneme','aktif','iptal') AND a.bitis > now()),
         private.yonetici_mi(),
         a.deneme_red,
         a.durum = 'bekliyor' AND NOT a.deneme_red AND private.telefon_gerekli()
  FROM public.abonelikler a WHERE a.kullanici_id = (SELECT auth.uid())
$$;

CREATE FUNCTION private.ozetle(metin text) RETURNS bytea
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT sha256(convert_to((SELECT tuz FROM private.ayarlar) || metin, 'UTF8'))
$$;
REVOKE ALL ON FUNCTION private.ozetle(text) FROM PUBLIC;

-- usta+1@x.com ve (Gmail'de) u.sta@gmail.com aynı kutudur.
CREATE FUNCTION private.sade_eposta(e text) RETURNS text
LANGUAGE sql IMMUTABLE SET search_path = '' AS $$
  SELECT CASE WHEN alan IN ('gmail.com','googlemail.com') THEN replace(ad, '.', '') || '@gmail.com' ELSE ad || '@' || alan END
  FROM (SELECT split_part(split_part(lower(btrim(e)), '@', 1), '+', 1) AS ad, split_part(lower(btrim(e)), '@', 2) AS alan) p
$$;
REVOKE ALL ON FUNCTION private.sade_eposta(text) FROM PUBLIC;

-- Her girişte çağrılır. Cihaz her durumda işaretlenir; deneme yalnız cihaz,
-- telefon ve e-posta ilk kez görülüyorsa başlar. Ödeyen herkes yine abone
-- olabilir.
CREATE FUNCTION private.deneme_baslat(p_cihaz text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  a public.abonelikler;
  gun integer := (SELECT deneme_gun FROM private.ayarlar);
  basliklar json := nullif(current_setting('request.headers', true), '')::json;
  ip text := coalesce(basliklar->>'cf-connecting-ip', split_part(basliklar->>'x-forwarded-for', ',', 1));
  yeni_cihaz boolean;
  yeni_eposta boolean;
  yeni_telefon boolean := true;
  tel text;
  ayni integer := 0;
BEGIN
  IF p_cihaz IS NULL OR length(p_cihaz) NOT BETWEEN 16 AND 200 THEN
    RAISE EXCEPTION 'cihaz gecersiz' USING ERRCODE = '22023';
  END IF;
  SELECT * INTO a FROM public.abonelikler WHERE kullanici_id = auth.uid() FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'oturum yok' USING ERRCODE = '42501';
  END IF;
  IF gun = 0 AND a.durum = 'bekliyor' THEN RETURN; END IF;
  IF a.durum = 'bekliyor' AND NOT a.deneme_red AND private.telefon_gerekli() THEN
    -- Cihaz zaten kullanılmışsa boşuna SMS gönderilmesin.
    IF EXISTS (SELECT 1 FROM private.deneme_izi WHERE tur = 'cihaz' AND ozet = private.ozetle(p_cihaz)) THEN
      UPDATE public.abonelikler SET deneme_red = true WHERE kullanici_id = a.kullanici_id;
    END IF;
    RETURN;
  END IF;

  INSERT INTO private.deneme_izi (tur, ozet) VALUES ('cihaz', private.ozetle(p_cihaz)) ON CONFLICT DO NOTHING;
  yeni_cihaz := FOUND;
  IF a.durum <> 'bekliyor' OR a.deneme_red THEN RETURN; END IF;
  INSERT INTO private.deneme_izi (tur, ozet) VALUES ('eposta', private.ozetle(private.sade_eposta(a.eposta))) ON CONFLICT DO NOTHING;
  yeni_eposta := FOUND;
  tel := private.telefon_onayli(a.kullanici_id);
  IF tel IS NOT NULL THEN
    INSERT INTO private.deneme_izi (tur, ozet) VALUES ('telefon', private.ozetle(tel)) ON CONFLICT DO NOTHING;
    yeni_telefon := FOUND;
  END IF;

  IF NOT (yeni_cihaz AND yeni_eposta AND yeni_telefon) THEN
    UPDATE public.abonelikler SET deneme_red = true WHERE kullanici_id = a.kullanici_id;
    RETURN;
  END IF;
  IF ip <> '' THEN
    DELETE FROM private.deneme_ip WHERE created_at < now() - interval '30 days';
    SELECT count(*) INTO ayni FROM private.deneme_ip WHERE ozet = private.ozetle(ip);
    INSERT INTO private.deneme_ip (ozet) VALUES (private.ozetle(ip));
  END IF;
  UPDATE public.abonelikler SET durum = 'deneme', bitis = now() + make_interval(days => gun), ayni_ip = ayni
  WHERE kullanici_id = a.kullanici_id;
END $$;
REVOKE ALL ON FUNCTION private.deneme_baslat(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION private.deneme_baslat(text) TO authenticated;

CREATE FUNCTION public.deneme_baslat(p_cihaz text) RETURNS void
LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$ SELECT private.deneme_baslat(p_cihaz) $$;
REVOKE ALL ON FUNCTION public.deneme_baslat(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.deneme_baslat(text) TO authenticated;

-- Bir ödemenin kullanılmayan günlerinin karşılığı, kuruşa yuvarlanmış.
-- Başlanan gün kullanılmış sayılır.
CREATE FUNCTION private.kalan_tutar(tutar numeric, baslangic timestamptz, bitis timestamptz) RETURNS numeric
LANGUAGE sql STABLE SET search_path = '' AS $$
  SELECT round(tutar
    * greatest(0, floor(extract(epoch FROM bitis - greatest(baslangic, now())) / 86400))
    / ceil(extract(epoch FROM bitis - baslangic) / 86400), 2)
$$;
REVOKE ALL ON FUNCTION private.kalan_tutar(numeric, timestamptz, timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION private.kalan_tutar(numeric, timestamptz, timestamptz) TO authenticated;

-- Şu an iade edilirse geri ödenecek tutar (kuruş). Yalnız gösterir.
CREATE FUNCTION public.abonelik_iade_kurus(p_kullanici uuid) RETURNS bigint
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
  SELECT (coalesce(sum(private.kalan_tutar(o.tutar, o.baslangic, o.bitis)), 0) * 100)::bigint
  FROM public.odemeler o WHERE o.kullanici_id = p_kullanici AND o.iade_at IS NULL
$$;

-- Yönetici işlemi; yetkiyi RLS denetler (SECURITY INVOKER).
-- 'yil'/'ay': p_kurus alınan ödemedir, kalan süreye eklenir.
-- 'iptal': dönem sonuna kadar kullanılır. 'iade': hemen kapanır; parayı
-- yönetici elle gönderir, fonksiyon kaydeder ve tutarı kuruş olarak döner.
CREATE FUNCTION public.abonelik_islem(p_kullanici uuid, p_islem text, p_kurus bigint DEFAULT NULL) RETURNS bigint
LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
  a public.abonelikler;
  bas timestamptz;
  son timestamptz;
  iade bigint;
BEGIN
  IF NOT private.yonetici_mi() THEN
    RAISE EXCEPTION 'yetki yok' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO a FROM public.abonelikler WHERE kullanici_id = p_kullanici FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'abone bulunamadi' USING ERRCODE = '22023';
  END IF;
  IF p_islem IN ('yil', 'ay') THEN
    IF p_kurus IS NULL OR p_kurus < 0 THEN
      RAISE EXCEPTION 'odeme tutari gerekli' USING ERRCODE = '22023';
    END IF;
    bas := CASE WHEN a.durum IN ('deneme','aktif','iptal') THEN greatest(a.bitis, now()) ELSE now() END;
    son := bas + CASE p_islem WHEN 'yil' THEN interval '1 year' ELSE interval '1 month' END;
    INSERT INTO public.odemeler (kullanici_id, tutar, baslangic, bitis)
    VALUES (p_kullanici, p_kurus::numeric / 100, bas, son);
    UPDATE public.abonelikler SET durum = 'aktif', bitis = son WHERE kullanici_id = p_kullanici;
  ELSIF p_islem = 'iptal' AND a.durum = 'aktif' THEN
    UPDATE public.abonelikler SET durum = 'iptal' WHERE kullanici_id = p_kullanici;
  ELSIF p_islem = 'iade' AND a.durum IN ('aktif', 'iptal') THEN
    iade := public.abonelik_iade_kurus(p_kullanici);
    UPDATE public.odemeler SET iade_tutari = private.kalan_tutar(tutar, baslangic, bitis), iade_at = now()
    WHERE kullanici_id = p_kullanici AND iade_at IS NULL AND bitis > now();
    UPDATE public.abonelikler SET durum = 'iade' WHERE kullanici_id = p_kullanici;
  ELSE
    RAISE EXCEPTION 'gecersiz islem' USING ERRCODE = '22023';
  END IF;
  RETURN iade;
END $$;

REVOKE ALL ON FUNCTION public.abonelik_durumum() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.abonelik_iade_kurus(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.abonelik_islem(uuid, text, bigint) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.abonelik_durumum() TO authenticated;
GRANT EXECUTE ON FUNCTION public.abonelik_iade_kurus(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.abonelik_islem(uuid, text, bigint) TO authenticated;

-- Geri alma (veri siler, yedek alıp iş sahibine sormadan çalıştırma):
--   DROP TRIGGER uye_eklendi ON auth.users;
--   DROP FUNCTION public.abonelik_islem(uuid, text, bigint), public.abonelik_iade_kurus(uuid), public.abonelik_durumum(), public.deneme_baslat(text);
--   DROP TABLE public.odemeler, public.abonelikler;
--   DROP SCHEMA private CASCADE;
