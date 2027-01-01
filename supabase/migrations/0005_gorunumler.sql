-- 0005: görünümler ve özet fonksiyonları.
-- Tasarım: docs/04-database-design.md, docs/modules/dashboard.md, docs/modules/reporting.md

-- security_invoker yazılmazsa görünüm satır güvenliğini atlar ve bütün teklifler herkese açılır.

create view public.ihale_ozeti with (security_invoker = true) as
select
  i.id,
  i.kurum_id,
  k.ad as kurum_adi,
  k.sehir_id,
  s.ad as sehir_adi,
  i.kategori_id,
  ka.ad as kategori_adi,
  ka.renk as kategori_rengi,
  i.urun_turu_id,
  u.ad as urun_adi,
  u.birim,
  coalesce(u.gorsel, ka.gorsel) as gorsel,
  i.baslik,
  i.aciklama,
  i.miktar,
  i.yayin_tarihi,
  i.son_tarih,
  i.iptal_tarihi,
  i.iptal_nedeni,
  i.olusturuldu,
  ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) as durum,
  i.son_tarih - ozel.bugun() as kalan_gun,
  exists (
    select 1
    from public.favori_ihale f
    where f.ihale_id = i.id and f.profil_id = (select auth.uid())
  ) as takipte,
  ozel.kucult(i.baslik || ' ' || k.ad || ' ' || u.ad || ' ' || i.aciklama) as arama_metni
from public.ihale i
join public.kurum k on k.id = i.kurum_id
join public.sehir s on s.id = k.sehir_id
join public.kategori ka on ka.id = i.kategori_id
join public.urun_turu u on u.id = i.urun_turu_id;

-- firma ve urun left join ile gelir: rolden firma.oku kaldırılırsa teklif listeden
-- kaybolmaz, yalnızca firma ve ürün adı boş kalır.
create view public.teklif_ozeti with (security_invoker = true) as
select
  t.id,
  t.ihale_id,
  i.baslik as ihale_basligi,
  ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) as ihale_durumu,
  i.son_tarih,
  k.ad as kurum_adi,
  t.firma_id,
  f.ad as firma_adi,
  t.urun_id,
  u.ad as urun_adi,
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
join public.urun_turu ut on ut.id = i.urun_turu_id
left join public.firma f on f.id = t.firma_id
left join public.urun u on u.id = t.urun_id;

revoke all on public.ihale_ozeti, public.teklif_ozeti from anon, authenticated;
grant select on public.ihale_ozeti, public.teklif_ozeti to authenticated;

-- Rol parametre olarak alınmaz, oturumdan bulunur. Açık ihalenin teklif sayısı
-- kurum dahil hiçbir özette yer almaz (G14, G25).
create function public.ana_sayfa_ozeti() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_rol text;
  v_kurum_id uuid := ozel.kurumum();
  v_firma_id uuid := ozel.firmam();
  v_bugun date := ozel.bugun();
begin
  select p.rol_kodu into v_rol
  from public.profil p
  where p.id = (select auth.uid()) and p.durum = 'onayli';
  if v_rol is null then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  if v_rol = 'kurum' then
    return (
      select jsonb_build_object(
        'acik_ihale', count(*) filter (where x.durum = 'acik'),
        'yakinda', count(*) filter (where x.durum = 'yakinda'),
        'sonuc_bekleyen', count(*) filter (
          where x.durum = 'kapali'
            and not exists (select 1 from public.ihale_sonucu s where s.ihale_id = x.id)
        ),
        -- Kapanan ihalenin sorusu artık yanıtlanamaz, bekleyen iş sayılmaz.
        'yanitsiz_soru', coalesce(sum(
          (select count(*) from public.ihale_sorusu q where q.ihale_id = x.id and q.yanit is null)
        ) filter (where x.durum = 'acik'), 0)
      )
      from (
        select i.id, ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) as durum
        from public.ihale i
        where i.kurum_id = v_kurum_id
      ) x
    );
  end if;

  if v_rol = 'firma' then
    return jsonb_build_object(
      'alanimda_acik', (
        select count(*)
        from public.ihale i
        where ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) = 'acik'
          and exists (
            select 1
            from public.urun u
            where u.firma_id = v_firma_id and u.kategori_id = i.kategori_id
          )
          and not exists (
            select 1
            from public.teklif t
            where t.ihale_id = i.id and t.firma_id = v_firma_id
          )
      ),
      -- İptal edilen ihaleden sonuç beklenmez.
      'bekleyen_teklif', (
        select count(*)
        from public.teklif t
        join public.ihale i on i.id = t.ihale_id
        where t.firma_id = v_firma_id and t.sonuc = 'bekliyor' and i.iptal_tarihi is null
      ),
      'kazanilan', (
        select count(*)
        from public.teklif t
        where t.firma_id = v_firma_id and t.sonuc = 'kazandi'
      ),
      'takip_son_3_gun', (
        select count(*)
        from public.favori_ihale f
        join public.ihale i on i.id = f.ihale_id
        where f.profil_id = (select auth.uid())
          and ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) = 'acik'
          and i.son_tarih - v_bugun <= 3
      )
    );
  end if;

  if v_rol = 'yonetici' then
    return jsonb_build_object(
      'onay_bekleyen', (select count(*) from public.profil p where p.durum = 'beklemede'),
      'kurum_sayisi', (
        select count(*) from public.profil p where p.rol_kodu = 'kurum' and p.durum = 'onayli'
      ),
      'firma_sayisi', (
        select count(*) from public.profil p where p.rol_kodu = 'firma' and p.durum = 'onayli'
      ),
      'acik_ihale', (
        select count(*)
        from public.ihale i
        where ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) = 'acik'
      )
    );
  end if;

  return jsonb_build_object(
    'acik_ihale', (
      select count(*)
      from public.ihale i
      where ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) = 'acik'
    ),
    'son_30_gunde_kapanan', (
      select count(*)
      from public.ihale i
      where i.iptal_tarihi is null
        and i.son_tarih < v_bugun
        and i.son_tarih >= v_bugun - 30
    ),
    'sonuc_bekleyen', (
      select count(*)
      from public.ihale i
      where ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) = 'kapali'
        and not exists (select 1 from public.ihale_sonucu s where s.ihale_id = i.id)
    ),
    -- G26: gizlenen teklif kaydı sayıya da girmez, girseydi açık ihaleye teklif geldiği anlaşılırdı.
    'bugunku_kayit', (
      select count(*)
      from public.islem_kaydi kayit
      left join public.ihale i on i.id = kayit.ihale_id
      where (kayit.zaman at time zone 'Europe/Istanbul')::date = v_bugun
        and (
          kayit.islem not like 'teklif.%'
          or (
            i.id is not null
            and ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) = 'kapali'
          )
        )
    )
  );
end;
$$;

-- İhale, son tarihine göre döneme girer. Firma adı ve tutar dönmez.
create function public.rapor_ozeti(p_baslangic date, p_bitis date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not ozel.yetkim_var('rapor.oku') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;
  if p_baslangic is null or p_bitis is null or p_baslangic > p_bitis then
    raise exception 'Başlangıç tarihi bitişten sonra olamaz.' using errcode = 'P0001', hint = 'F21';
  end if;
  if extract(year from p_baslangic) not between 2000 and 2100
    or extract(year from p_bitis) not between 2000 and 2100 then
    raise exception 'Tarihlerin yılı 2000 ile 2100 arasında olmalıdır.' using errcode = 'P0001', hint = 'G8';
  end if;

  return (
    with donem as (
      select
        i.id,
        i.kategori_id,
        i.son_tarih,
        ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) as durum
      from public.ihale i
      where i.son_tarih between p_baslangic and p_bitis
    )
    select jsonb_build_object(
      'toplam_ihale', (select count(*) from donem),
      'duruma_gore', (
        select jsonb_build_object(
          'yakinda', count(*) filter (where d.durum = 'yakinda'),
          'acik', count(*) filter (where d.durum = 'acik'),
          'kapali', count(*) filter (where d.durum = 'kapali'),
          'iptal', count(*) filter (where d.durum = 'iptal')
        )
        from donem d
      ),
      'kategoriye_gore', (
        select coalesce(
          jsonb_agg(
            jsonb_build_object('ad', g.ad, 'renk', g.renk, 'sayi', g.sayi)
            order by g.sayi desc, g.ad
          ),
          '[]'
        )
        from (
          select k.ad, k.renk, count(*) as sayi
          from donem d
          join public.kategori k on k.id = d.kategori_id
          group by k.id
        ) g
      ),
      -- Boş aylar da yazılır, atlanan ay grafikte yanıltıcı olur.
      'aya_gore', (
        select jsonb_agg(
          jsonb_build_object(
            'ay', to_char(a.ay, 'YYYY-MM'),
            'sayi', (select count(*) from donem d where date_trunc('month', d.son_tarih::timestamp) = a.ay)
          )
          order by a.ay
        )
        from generate_series(
          date_trunc('month', p_baslangic::timestamp), p_bitis::timestamp, interval '1 month'
        ) as a(ay)
      ),
      'kapanan_ihale', (select count(*) from donem d where d.durum = 'kapali'),
      'sonuclanan_ihale', (
        select count(*) from donem d join public.ihale_sonucu s on s.ihale_id = d.id
      ),
      -- G14, G19: açık ve iptal edilen ihalenin teklif sayısı ortalamadan da anlaşılmamalı.
      'ortalama_teklif_sayisi', (
        select round(avg((select count(*) from public.teklif t where t.ihale_id = d.id)), 1)
        from donem d
        where d.durum = 'kapali'
      )
    )
  );
end;
$$;

revoke execute on function public.ana_sayfa_ozeti(), public.rapor_ozeti(date, date)
  from public, anon, authenticated;
grant execute on function public.ana_sayfa_ozeti(), public.rapor_ozeti(date, date) to authenticated;
