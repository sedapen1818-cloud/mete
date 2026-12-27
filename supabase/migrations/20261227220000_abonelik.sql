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

CREATE TABLE public.abonelikler (
  kullanici_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  eposta text NOT NULL,
  ad text NOT NULL DEFAULT '',
  durum text NOT NULL DEFAULT 'bekliyor' CHECK (durum IN ('bekliyor','aktif','iptal','iade')),
  bitis timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  row_version bigint NOT NULL DEFAULT 1 CHECK (row_version > 0),
  CHECK (durum <> 'aktif' OR bitis IS NOT NULL)
);
CREATE INDEX abonelikler_created_idx ON public.abonelikler (created_at DESC);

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

-- Yeni üye her zaman 'bekliyor' başlar. Ad, kullanıcının yazdığı metindir:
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

-- Uygulamanın her açılışta sorduğu soru. Süre sunucu saatine göre ölçülür.
CREATE FUNCTION public.abonelik_durumum()
RETURNS TABLE (durum text, bitis timestamptz, yonetici boolean, simdi timestamptz)
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
  SELECT CASE WHEN a.durum = 'aktif' AND a.bitis <= now() THEN 'bitti' ELSE a.durum END,
         a.bitis, private.yonetici_mi(), now()
  FROM public.abonelikler a WHERE a.kullanici_id = (SELECT auth.uid())
$$;

-- Yönetici işlemi. 'yil'/'ay': süren aboneliğe ekler, yoksa bugünden başlatır.
-- 'iptal' ve 'iade' hemen kapatır. Yetkiyi RLS denetler (SECURITY INVOKER).
CREATE FUNCTION public.abonelik_islem(p_kullanici uuid, p_islem text) RETURNS void
LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
BEGIN
  IF p_islem IN ('yil', 'ay') THEN
    UPDATE public.abonelikler a SET
      durum = 'aktif',
      bitis = CASE WHEN a.durum = 'aktif' THEN greatest(a.bitis, now()) ELSE now() END
              + CASE p_islem WHEN 'yil' THEN interval '1 year' ELSE interval '1 month' END
    WHERE a.kullanici_id = p_kullanici;
  ELSIF p_islem IN ('iptal', 'iade') THEN
    UPDATE public.abonelikler a SET durum = p_islem WHERE a.kullanici_id = p_kullanici;
  ELSE
    RAISE EXCEPTION 'gecersiz islem' USING ERRCODE = '22023';
  END IF;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'yetki yok ya da abone bulunamadi' USING ERRCODE = '42501';
  END IF;
END $$;

REVOKE ALL ON FUNCTION public.abonelik_durumum() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.abonelik_islem(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.abonelik_durumum() TO authenticated;
GRANT EXECUTE ON FUNCTION public.abonelik_islem(uuid, text) TO authenticated;

-- Geri alma (veri siler, yedek alıp iş sahibine sormadan çalıştırma):
--   DROP TRIGGER uye_eklendi ON auth.users;
--   DROP FUNCTION public.abonelik_islem(uuid, text), public.abonelik_durumum();
--   DROP TABLE public.abonelikler;
--   DROP SCHEMA private CASCADE;
