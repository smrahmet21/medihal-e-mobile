-- 0007: onay bekleyen ve askıdaki firmalar diğer kullanıcılara görünmez (G20).
-- Kaynak: docs/06-authentication-authorization.md "Satır güvenliği"

-- Başkasının profil satırı okunamadığı için durum bu fonksiyonla sorulur.
create function ozel.hesap_onayli(p_profil_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.profil p where p.id = p_profil_id and p.durum = 'onayli'
  );
$$;

-- teklif_ozeti kullanır. Teklif satırını görebilen, firma sonradan askıya alınsa da
-- teklifin kimden ve hangi ürünle geldiğini görür.
create function ozel.firma_adi(p_firma_id uuid) returns text
language sql stable security definer set search_path = '' as $$
  select f.ad from public.firma f where f.id = p_firma_id;
$$;

create function ozel.urun_adi(p_urun_id uuid) returns text
language sql stable security definer set search_path = '' as $$
  select u.ad from public.urun u where u.id = p_urun_id;
$$;

revoke execute on function
  ozel.hesap_onayli(uuid), ozel.firma_adi(uuid), ozel.urun_adi(uuid)
from public, anon, authenticated;
grant execute on function
  ozel.hesap_onayli(uuid), ozel.firma_adi(uuid), ozel.urun_adi(uuid)
to authenticated;

-- Yönetici, onaylayacağı firmanın adını görebilmelidir.
alter policy firma_oku on public.firma
  using (
    profil_id = (select auth.uid())
    or (select ozel.yetkim_var('kullanici.yonet'))
    or ((select ozel.yetkim_var('firma.oku')) and ozel.hesap_onayli(profil_id))
  );

-- Alt sorgu firma tablosunun kendi satır kuralından geçer.
alter policy urun_oku on public.urun
  using (
    (select ozel.yetkim_var('firma.oku'))
    and exists (select 1 from public.firma f where f.id = firma_id)
  );

create or replace view public.teklif_ozeti with (security_invoker = true) as
select
  t.id,
  t.ihale_id,
  i.baslik as ihale_basligi,
  ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) as ihale_durumu,
  i.son_tarih,
  k.ad as kurum_adi,
  t.firma_id,
  ozel.firma_adi(t.firma_id) as firma_adi,
  t.urun_id,
  ozel.urun_adi(t.urun_id) as urun_adi,
  t.birim_fiyat_kurus,
  i.miktar,
  ut.birim,
  i.miktar * t.birim_fiyat_kurus as toplam_kurus,
  t.teslim_gunu,
  t.aciklama,
  t.sonuc,
  t.verildi,
  t.guncellendi
from public.teklif t
join public.ihale i on i.id = t.ihale_id
join public.kurum k on k.id = i.kurum_id
join public.urun_turu ut on ut.id = i.urun_turu_id;
