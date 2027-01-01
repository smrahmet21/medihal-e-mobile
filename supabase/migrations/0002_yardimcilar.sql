-- 0002: ozel şeması ve yardımcı fonksiyonlar. Tasarım: docs/04-database-design.md
-- Bu şema API'ye açılmaz. Satır kuralları, görünümler ve işlem fonksiyonları kullanır.

create schema ozel;
comment on schema ozel is 'API''ye açılmayan yardımcı fonksiyonlar.';

-- Sunucu UTC ile çalışır, ihale günü Türkiye saatine göre değişir.
create function ozel.bugun() returns date
language sql stable security definer set search_path = '' as $$
  select (now() at time zone 'Europe/Istanbul')::date;
$$;

-- G20, G22: askıdaki ve beklemedeki hesap için her zaman false.
create function ozel.yetkim_var(p_yetki text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.profil p
    join public.rol_yetki ry on ry.rol_kodu = p.rol_kodu
    where p.id = (select auth.uid())
      and p.durum = 'onayli'
      and ry.yetki_kodu = p_yetki
  );
$$;

create function ozel.kurumum() returns uuid
language sql stable security definer set search_path = '' as $$
  select k.id
  from public.kurum k
  join public.profil p on p.id = k.profil_id
  where p.id = (select auth.uid())
    and p.durum = 'onayli';
$$;

create function ozel.firmam() returns uuid
language sql stable security definer set search_path = '' as $$
  select f.id
  from public.firma f
  join public.profil p on p.id = f.profil_id
  where p.id = (select auth.uid())
    and p.durum = 'onayli';
$$;

create function ozel.ihale_durumu(p_yayin date, p_son date, p_iptal timestamptz) returns text
language sql stable security definer set search_path = '' as $$
  select case
    when p_iptal is not null then 'iptal'
    when ozel.bugun() < p_yayin then 'yakinda'
    when ozel.bugun() <= p_son then 'acik'
    else 'kapali'
  end;
$$;

-- G15, G19, G25: yetki tek başına yetmez. Rol ayrıca sorulduğu için teklif.incele
-- yöneticiye tabloya elle yazılarak verilse bile yönetici teklif göremez.
create function ozel.teklif_inceleyebilir(p_ihale_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.ihale i
    join public.profil p on p.id = (select auth.uid())
    where i.id = p_ihale_id
      and ozel.yetkim_var('teklif.incele')
      and ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) = 'kapali'
      and (
        p.rol_kodu = 'denetci'
        or (p.rol_kodu = 'kurum' and i.kurum_id = ozel.kurumum())
      )
  );
$$;

-- lower() tek başına "I" harfini "i" yapar. Uygulamadaki turkceKucult ile aynı sonucu verir.
create function ozel.kucult(p_metin text) returns text
language sql immutable security definer set search_path = '' as $$
  select lower(translate(p_metin, 'Iİ', 'ıi'));
$$;

-- G26: açıklamaya fiyat ve teklif sayısı yazılmaz.
create function ozel.kayit_yaz(p_islem text, p_ihale_id uuid, p_aciklama text) returns void
language sql volatile security definer set search_path = '' as $$
  insert into public.islem_kaydi (profil_id, yapan_adi, islem, ihale_id, aciklama)
  select p.id, coalesce(p.ad_soyad, 'Sistem'), p_islem, p_ihale_id, left(p_aciklama, 300)
  from (select auth.uid() as id) oturum
  left join public.profil p on p.id = oturum.id;
$$;

-- İptal ve hesap bildirimi tercihe bakmadan gider.
create function ozel.bildir(p_profil_id uuid, p_ihale_id uuid, p_tur text, p_metin text) returns void
language sql volatile security definer set search_path = '' as $$
  insert into public.bildirim (profil_id, ihale_id, tur, metin)
  select p_profil_id, p_ihale_id, p_tur, left(p_metin, 300)
  where p_tur in ('iptal', 'hesap')
    or exists (
      select 1
      from public.bildirim_tercihi t
      where t.profil_id = p_profil_id
        and case p_tur
          when 'yeni_ihale' then t.yeni_ihale
          when 'sonuc' then t.sonuc
          when 'soru' then t.soru
        end
    );
$$;

-- İzinler: yalnızca satır kurallarının ve görünümlerin çağırdıkları açılır.
-- kayit_yaz ve bildir açılsaydı kullanıcı başkası adına kayıt ve bildirim yazabilirdi.

revoke all on schema ozel from public;
revoke execute on all functions in schema ozel from public, anon, authenticated;

grant usage on schema ozel to authenticated;
grant execute on function
  ozel.bugun(),
  ozel.yetkim_var(text),
  ozel.kurumum(),
  ozel.firmam(),
  ozel.ihale_durumu(date, date, timestamptz),
  ozel.teklif_inceleyebilir(uuid),
  ozel.kucult(text)
to authenticated;
