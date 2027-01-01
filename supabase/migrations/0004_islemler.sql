-- 0004: işlem fonksiyonları ve tetikleyiciler.
-- Tasarım: docs/04-database-design.md, kurallar: docs/02-functional-requirements.md
--
-- Her fonksiyon önce yetki ve sahipliğe bakar. Yetki hatası 42501, kural hatası P0001 döner,
-- hint alanında kural numarası bulunur. Hiçbir mesaja, kayda ve bildirime fiyat yazılmaz (K6, G26).

-- İhale

create function public.ihale_kaydet(
  p_id uuid,
  p_baslik text,
  p_aciklama text,
  p_kategori_id integer,
  p_urun_turu_id integer,
  p_miktar integer,
  p_yayin_tarihi date,
  p_son_tarih date,
  p_sartlar text[]
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_kurum_id uuid := ozel.kurumum();
  v_baslik text := btrim(p_baslik, E' \t\r\n');
  v_aciklama text := btrim(p_aciklama, E' \t\r\n');
  v_sartlar text[] := coalesce(p_sartlar, '{}');
  v_eski public.ihale%rowtype;
  v_id uuid;
begin
  if v_kurum_id is null or not ozel.yetkim_var('ihale.yaz') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  if p_id is not null then
    select * into v_eski from public.ihale where id = p_id for update;
    if not found then
      raise exception 'Bu ihale artık yok.' using errcode = 'P0001', hint = 'G18';
    end if;
    if v_eski.kurum_id <> v_kurum_id then
      raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
    end if;
    if ozel.ihale_durumu(v_eski.yayin_tarihi, v_eski.son_tarih, v_eski.iptal_tarihi) <> 'yakinda' then
      raise exception 'İhale yalnızca yayın tarihi gelmeden düzenlenebilir.'
        using errcode = 'P0001', hint = 'G18';
    end if;
    if p_kategori_id is distinct from v_eski.kategori_id
      or p_urun_turu_id is distinct from v_eski.urun_turu_id then
      raise exception 'Firmalara bildirim gittiği için kategori ve ürün değiştirilemez.'
        using errcode = 'P0001', hint = 'G18';
    end if;
  end if;

  if coalesce(char_length(v_baslik), 0) not between 3 and 150 then
    raise exception 'Başlık 3 ile 150 karakter arasında olmalıdır.' using errcode = 'P0001', hint = 'G1';
  end if;
  if coalesce(char_length(v_aciklama), 0) not between 10 and 2000 then
    raise exception 'Açıklama 10 ile 2000 karakter arasında olmalıdır.' using errcode = 'P0001', hint = 'G2';
  end if;

  -- Sonradan pasif yapılan kategori, daha önce açılmış ihalenin düzenlenmesini engellemez.
  if p_id is null then
    if not exists (select 1 from public.kategori k where k.id = p_kategori_id and k.aktif) then
      raise exception 'Listeden geçerli bir kategori seçin.' using errcode = 'P0001', hint = 'G3';
    end if;
    if not exists (
      select 1
      from public.urun_turu u
      where u.id = p_urun_turu_id and u.kategori_id = p_kategori_id and u.aktif
    ) then
      raise exception 'İstenen ürün, seçilen kategorinin ürünlerinden biri olmalıdır.'
        using errcode = 'P0001', hint = 'G9';
    end if;
  end if;

  if coalesce(p_miktar, 0) not between 1 and 1000000 then
    raise exception 'Miktar 1 ile 1.000.000 arasında olmalıdır.' using errcode = 'P0001', hint = 'G9';
  end if;

  if p_yayin_tarihi is null or p_son_tarih is null then
    raise exception 'Yayın tarihi ve son tarih zorunludur.' using errcode = 'P0001', hint = 'G4';
  end if;
  if extract(year from p_yayin_tarihi) not between 2000 and 2100
    or extract(year from p_son_tarih) not between 2000 and 2100 then
    raise exception 'Tarihlerin yılı 2000 ile 2100 arasında olmalıdır.' using errcode = 'P0001', hint = 'G8';
  end if;
  if p_son_tarih < p_yayin_tarihi then
    raise exception 'Son tarih yayın tarihinden önce olamaz.' using errcode = 'P0001', hint = 'G5';
  end if;
  if p_yayin_tarihi < ozel.bugun() then
    raise exception 'Yayın tarihi bugünden önce olamaz.' using errcode = 'P0001', hint = 'G18';
  end if;

  if cardinality(v_sartlar) > 20 then
    raise exception 'En çok 20 şart eklenebilir.' using errcode = 'P0001', hint = 'G23';
  end if;
  if exists (
    select 1
    from unnest(v_sartlar) m
    where coalesce(char_length(btrim(m, E' \t\r\n')), 0) not between 3 and 300
  ) then
    raise exception 'Her şart 3 ile 300 karakter arasında olmalıdır.' using errcode = 'P0001', hint = 'G23';
  end if;

  if p_id is null then
    insert into public.ihale
      (kurum_id, kategori_id, urun_turu_id, baslik, aciklama, miktar, yayin_tarihi, son_tarih)
    values
      (v_kurum_id, p_kategori_id, p_urun_turu_id, v_baslik, v_aciklama, p_miktar, p_yayin_tarihi, p_son_tarih)
    returning id into v_id;
  else
    v_id := p_id;
    update public.ihale
    set baslik = v_baslik,
        aciklama = v_aciklama,
        miktar = p_miktar,
        yayin_tarihi = p_yayin_tarihi,
        son_tarih = p_son_tarih
    where id = v_id;
    delete from public.ihale_sarti where ihale_id = v_id;
  end if;

  insert into public.ihale_sarti (ihale_id, sira, metin)
  select v_id, s.sira, btrim(s.metin, E' \t\r\n')
  from unnest(v_sartlar) with ordinality as s(metin, sira);

  return v_id;
end;
$$;

-- G19: iptal metni teklif verenle takip edene aynıdır, kimin teklif verdiği anlaşılmaz.
create function public.ihale_iptal(p_ihale_id uuid, p_neden text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_kurum_id uuid := ozel.kurumum();
  v_neden text := btrim(p_neden, E' \t\r\n');
  v_ihale public.ihale%rowtype;
begin
  if v_kurum_id is null or not ozel.yetkim_var('ihale.yaz') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  select * into v_ihale from public.ihale where id = p_ihale_id for update;
  if not found then
    raise exception 'Bu ihale artık yok.' using errcode = 'P0001', hint = 'G19';
  end if;
  if v_ihale.kurum_id <> v_kurum_id then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;
  if ozel.ihale_durumu(v_ihale.yayin_tarihi, v_ihale.son_tarih, v_ihale.iptal_tarihi) <> 'acik' then
    raise exception 'Yalnızca açık ihale iptal edilebilir.' using errcode = 'P0001', hint = 'G19';
  end if;
  if coalesce(char_length(v_neden), 0) not between 10 and 500 then
    raise exception 'İptal nedeni 10 ile 500 karakter arasında olmalıdır.' using errcode = 'P0001', hint = 'G19';
  end if;

  update public.ihale
  set iptal_tarihi = now(), iptal_nedeni = v_neden
  where id = p_ihale_id;

  perform ozel.bildir(alici.profil_id, p_ihale_id, 'iptal', v_ihale.baslik || ' ihalesi iptal edildi.')
  from (
    select f.profil_id
    from public.teklif t
    join public.firma f on f.id = t.firma_id
    where t.ihale_id = p_ihale_id
    union
    select fi.profil_id
    from public.favori_ihale fi
    where fi.ihale_id = p_ihale_id
  ) alici;
end;
$$;

-- Teklif

create function public.teklif_ver(
  p_ihale_id uuid,
  p_urun_id uuid,
  p_birim_fiyat_kurus bigint,
  p_teslim_gunu integer,
  p_aciklama text,
  p_sart_yanitlari jsonb
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_firma_id uuid := ozel.firmam();
  v_aciklama text := btrim(coalesce(p_aciklama, ''), E' \t\r\n');
  v_yanitlar jsonb := coalesce(p_sart_yanitlari, '[]');
  v_ihale public.ihale%rowtype;
  v_sart_sayisi integer;
  v_gelen integer;
  v_gecerli integer;
  v_teklif_id uuid;
  v_yeni boolean;
begin
  -- 1. Yetki
  if v_firma_id is null or not ozel.yetkim_var('teklif.ver') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  -- 2. Kilit, aynı anda iptal edilen ihaleye teklif yazılmasını önler.
  select * into v_ihale from public.ihale where id = p_ihale_id for share;
  if not found then
    raise exception 'Bu ihale artık yok.' using errcode = 'P0001', hint = 'G11';
  end if;

  -- 3. Durum
  if ozel.ihale_durumu(v_ihale.yayin_tarihi, v_ihale.son_tarih, v_ihale.iptal_tarihi) <> 'acik' then
    raise exception 'Teklif yalnızca ihale açıkken verilebilir, değiştirilebilir veya geri çekilebilir.'
      using errcode = 'P0001', hint = 'G11';
  end if;

  -- 4. Ürün. Kilit, ürünün kategorisinin aynı anda değişmesini önler.
  if not exists (
    select 1
    from public.urun u
    where u.firma_id = v_firma_id and u.kategori_id = v_ihale.kategori_id
  ) then
    raise exception 'Teklif vermek için bu alanda ürün ekleyin.' using errcode = 'P0001', hint = 'G10';
  end if;
  perform 1
  from public.urun u
  where u.id = p_urun_id and u.firma_id = v_firma_id and u.kategori_id = v_ihale.kategori_id
  for share;
  if not found then
    raise exception 'Bu alandaki kendi ürünlerinizden birini seçin.' using errcode = 'P0001', hint = 'G10';
  end if;

  -- 5. Sınırlar. Tablodaki kısıta kalsaydı hata ayrıntısında fiyat görünürdü.
  if coalesce(p_birim_fiyat_kurus, 0) not between 1 and 1000000000 then
    raise exception 'Birim fiyat 0,01 ile 10.000.000 TL arasında olmalıdır.'
      using errcode = 'P0001', hint = 'G12';
  end if;
  if coalesce(p_teslim_gunu, 0) not between 1 and 365 then
    raise exception 'Teslim süresi 1 ile 365 gün arasında olmalıdır.' using errcode = 'P0001', hint = 'G12';
  end if;
  if char_length(v_aciklama) > 1000 then
    raise exception 'Açıklama en çok 1000 karakter olabilir.' using errcode = 'P0001', hint = 'G12';
  end if;

  -- 6. Şartlar: her şarta tam bir yanıt, başka ihalenin şartı yok.
  if jsonb_typeof(v_yanitlar) <> 'array' then
    raise exception 'Her şart için Karşılıyor veya Karşılamıyor seçin.' using errcode = 'P0001', hint = 'G23';
  end if;
  select count(*) into v_sart_sayisi from public.ihale_sarti s where s.ihale_id = p_ihale_id;
  select count(*), count(distinct s.id) filter (where y.karsiliyor is not null)
  into v_gelen, v_gecerli
  from jsonb_to_recordset(v_yanitlar) as y(sart_id uuid, karsiliyor boolean)
  left join public.ihale_sarti s on s.id = y.sart_id and s.ihale_id = p_ihale_id;
  if v_gelen <> v_sart_sayisi or v_gecerli <> v_sart_sayisi then
    raise exception 'Her şart için Karşılıyor veya Karşılamıyor seçin.' using errcode = 'P0001', hint = 'G23';
  end if;
  if exists (
    select 1
    from jsonb_to_recordset(v_yanitlar) as y(aciklama text)
    where char_length(btrim(y.aciklama, E' \t\r\n')) > 300
  ) then
    raise exception 'Şart açıklaması en çok 300 karakter olabilir.' using errcode = 'P0001', hint = 'G23';
  end if;

  -- 7. Yazma. xmax yalnızca yeni eklenen satırda 0'dır.
  insert into public.teklif (ihale_id, firma_id, urun_id, birim_fiyat_kurus, teslim_gunu, aciklama)
  values (p_ihale_id, v_firma_id, p_urun_id, p_birim_fiyat_kurus, p_teslim_gunu, v_aciklama)
  on conflict (ihale_id, firma_id) do update -- G13
  set urun_id = excluded.urun_id,
      birim_fiyat_kurus = excluded.birim_fiyat_kurus,
      teslim_gunu = excluded.teslim_gunu,
      aciklama = excluded.aciklama,
      guncellendi = now()
  returning id, xmax = 0 into v_teklif_id, v_yeni;

  delete from public.teklif_sart_yaniti where teklif_id = v_teklif_id;
  insert into public.teklif_sart_yaniti (teklif_id, sart_id, karsiliyor, aciklama)
  select v_teklif_id, y.sart_id, y.karsiliyor, btrim(coalesce(y.aciklama, ''), E' \t\r\n')
  from jsonb_to_recordset(v_yanitlar) as y(sart_id uuid, karsiliyor boolean, aciklama text);

  -- 8. Kayıt, ihale kapanana kadar görünmez (G26).
  if v_yeni then
    perform ozel.kayit_yaz('teklif.ver', p_ihale_id, v_ihale.baslik || ' ihalesine teklif verdi.');
  else
    perform ozel.kayit_yaz('teklif.degistir', p_ihale_id, v_ihale.baslik || ' ihalesindeki teklifini değiştirdi.');
  end if;

  return v_teklif_id;
end;
$$;

create function public.teklif_geri_cek(p_ihale_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_firma_id uuid := ozel.firmam();
  v_ihale public.ihale%rowtype;
begin
  if v_firma_id is null or not ozel.yetkim_var('teklif.ver') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  select * into v_ihale from public.ihale where id = p_ihale_id for share;
  if not found then
    raise exception 'Bu ihale artık yok.' using errcode = 'P0001', hint = 'G11';
  end if;
  if ozel.ihale_durumu(v_ihale.yayin_tarihi, v_ihale.son_tarih, v_ihale.iptal_tarihi) <> 'acik' then
    raise exception 'Teklif yalnızca ihale açıkken verilebilir, değiştirilebilir veya geri çekilebilir.'
      using errcode = 'P0001', hint = 'G11';
  end if;

  delete from public.teklif where ihale_id = p_ihale_id and firma_id = v_firma_id;
  if not found then
    raise exception 'Bu ihalede teklifiniz yok.' using errcode = 'P0001', hint = 'G11';
  end if;

  perform ozel.kayit_yaz('teklif.geri_cek', p_ihale_id, v_ihale.baslik || ' ihalesindeki teklifini geri çekti.');
end;
$$;

-- G14, G15: sahibi olmayana sıfır dönmez, sıfır da bilgidir.
create function public.teklif_sayisi(p_ihale_id uuid) returns integer
language plpgsql stable security definer set search_path = '' as $$
begin
  if not ozel.yetkim_var('ihale.yaz') or not exists (
    select 1
    from public.ihale i
    where i.id = p_ihale_id and i.kurum_id = ozel.kurumum()
  ) then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  return (select count(*) from public.teklif t where t.ihale_id = p_ihale_id);
end;
$$;

-- G17: açık ihalenin teklifi hesaba girseydi, aralıktaki değişimden rakibin fiyatı anlaşılırdı.
create function public.teklif_araligi(p_ihale_id uuid)
returns table (alt bigint, orta bigint, ust bigint, teklif_sayisi integer)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_firma_id uuid := ozel.firmam();
  v_urun_turu_id smallint;
begin
  if v_firma_id is null or not ozel.yetkim_var('teklif.ver') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  -- Kategoride ürünü olmayan firmaya satır dönmez.
  select i.urun_turu_id into v_urun_turu_id
  from public.ihale i
  where i.id = p_ihale_id
    and exists (
      select 1
      from public.urun u
      where u.firma_id = v_firma_id and u.kategori_id = i.kategori_id
    );
  if not found then
    return;
  end if;

  return query
  select
    percentile_disc(0.25) within group (order by t.birim_fiyat_kurus),
    percentile_disc(0.50) within group (order by t.birim_fiyat_kurus),
    percentile_disc(0.75) within group (order by t.birim_fiyat_kurus),
    count(*)::integer
  from public.teklif t
  join public.ihale i on i.id = t.ihale_id
  where i.urun_turu_id = v_urun_turu_id
    and i.iptal_tarihi is null
    and i.son_tarih < ozel.bugun()
    and i.son_tarih >= ozel.bugun() - interval '12 months'
  having count(*) >= 5 and count(distinct t.firma_id) >= 3;
end;
$$;

create function public.kazanan_sec(p_ihale_id uuid, p_teklif_id uuid, p_gerekce text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_kurum_id uuid := ozel.kurumum();
  v_gerekce text := btrim(p_gerekce, E' \t\r\n');
  v_ihale public.ihale%rowtype;
begin
  -- 1. Yetki ve sahiplik
  if v_kurum_id is null or not ozel.yetkim_var('kazanan.sec') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;
  select * into v_ihale from public.ihale where id = p_ihale_id for update;
  if not found or v_ihale.kurum_id <> v_kurum_id then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  -- 2. Durum
  if ozel.ihale_durumu(v_ihale.yayin_tarihi, v_ihale.son_tarih, v_ihale.iptal_tarihi) <> 'kapali' then
    raise exception 'Kazanan yalnızca ihale kapandıktan sonra seçilebilir.'
      using errcode = 'P0001', hint = 'G16';
  end if;
  if exists (select 1 from public.ihale_sonucu s where s.ihale_id = p_ihale_id) then
    raise exception 'Bu ihalenin kazananı seçilmiş, seçim değiştirilemez.'
      using errcode = 'P0001', hint = 'G16';
  end if;

  -- 3. Teklif ve gerekçe
  if not exists (
    select 1 from public.teklif t where t.id = p_teklif_id and t.ihale_id = p_ihale_id
  ) then
    raise exception 'Bu ihaleye verilmiş tekliflerden birini seçin.' using errcode = 'P0001', hint = 'G16';
  end if;
  if coalesce(char_length(v_gerekce), 0) not between 10 and 500 then
    raise exception 'Gerekçe 10 ile 500 karakter arasında olmalıdır.' using errcode = 'P0001', hint = 'G16';
  end if;

  -- 4. Yazma
  insert into public.ihale_sonucu (ihale_id, teklif_id, gerekce)
  values (p_ihale_id, p_teklif_id, v_gerekce);
  update public.teklif
  set sonuc = case when id = p_teklif_id then 'kazandi' else 'kaybetti' end
  where ihale_id = p_ihale_id;

  -- 5. Her firma yalnızca kendi sonucunu öğrenir.
  perform ozel.bildir(
    f.profil_id,
    p_ihale_id,
    'sonuc',
    v_ihale.baslik || case
      when t.id = p_teklif_id then ': teklifiniz kazandı.'
      else ': bu ihaleyi kazanamadınız.'
    end
  )
  from public.teklif t
  join public.firma f on f.id = t.firma_id
  where t.ihale_id = p_ihale_id;

  -- 6. Kazananın adı yazılmaz, kaydı yönetici de okur.
  perform ozel.kayit_yaz('kazanan.sec', p_ihale_id, v_ihale.baslik || ' ihalesinin kazananını seçti.');
end;
$$;

-- Sorular. Soran firma hiçbir yanıtta ve işlem kaydında yer almaz (G24).

create function public.soru_sor(p_ihale_id uuid, p_soru text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_firma_id uuid := ozel.firmam();
  v_soru text := btrim(p_soru, E' \t\r\n');
  v_ihale public.ihale%rowtype;
  v_id uuid;
begin
  if v_firma_id is null or not ozel.yetkim_var('soru.sor') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  select * into v_ihale from public.ihale where id = p_ihale_id for share;
  if not found then
    raise exception 'Bu ihale artık yok.' using errcode = 'P0001', hint = 'G24';
  end if;
  if ozel.ihale_durumu(v_ihale.yayin_tarihi, v_ihale.son_tarih, v_ihale.iptal_tarihi) <> 'acik' then
    raise exception 'Soru yalnızca ihale açıkken sorulabilir.' using errcode = 'P0001', hint = 'G24';
  end if;
  if coalesce(char_length(v_soru), 0) not between 10 and 500 then
    raise exception 'Soru 10 ile 500 karakter arasında olmalıdır.' using errcode = 'P0001', hint = 'G24';
  end if;

  insert into public.ihale_sorusu (ihale_id, firma_id, soru)
  values (p_ihale_id, v_firma_id, v_soru)
  returning id into v_id;

  perform ozel.bildir(k.profil_id, p_ihale_id, 'soru', v_ihale.baslik || ' ihalesine yeni soru geldi.')
  from public.kurum k
  where k.id = v_ihale.kurum_id;

  return v_id;
end;
$$;

create function public.soru_yanitla(p_soru_id uuid, p_yanit text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_kurum_id uuid := ozel.kurumum();
  v_yanit text := btrim(p_yanit, E' \t\r\n');
  v_soru public.ihale_sorusu%rowtype;
  v_ihale public.ihale%rowtype;
begin
  if v_kurum_id is null or not ozel.yetkim_var('soru.yanitla') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;
  select * into v_soru from public.ihale_sorusu where id = p_soru_id for update;
  select * into v_ihale from public.ihale where id = v_soru.ihale_id for share;
  if not found or v_ihale.kurum_id <> v_kurum_id then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  if ozel.ihale_durumu(v_ihale.yayin_tarihi, v_ihale.son_tarih, v_ihale.iptal_tarihi) <> 'acik' then
    raise exception 'Soru yalnızca ihale açıkken yanıtlanabilir.' using errcode = 'P0001', hint = 'G24';
  end if;
  if v_soru.yanit is not null then
    raise exception 'Bu soru yanıtlanmış, yanıt değiştirilemez.' using errcode = 'P0001', hint = 'G24';
  end if;
  if coalesce(char_length(v_yanit), 0) not between 1 and 1000 then
    raise exception 'Yanıt 1 ile 1000 karakter arasında olmalıdır.' using errcode = 'P0001', hint = 'G24';
  end if;

  update public.ihale_sorusu
  set yanit = v_yanit, yanitlandi = now()
  where id = p_soru_id;

  perform ozel.bildir(f.profil_id, v_ihale.id, 'soru', v_ihale.baslik || ': sorunuz yanıtlandı.')
  from public.firma f
  where f.id = v_soru.firma_id;
end;
$$;

create function public.ihale_sorulari(p_ihale_id uuid)
returns table (
  id uuid,
  soru text,
  yanit text,
  soruldu timestamptz,
  yanitlandi timestamptz,
  benim boolean
)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_firma_id uuid := ozel.firmam();
begin
  if not ozel.yetkim_var('ihale.oku') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  return query
  select s.id, s.soru, s.yanit, s.soruldu, s.yanitlandi, coalesce(s.firma_id = v_firma_id, false)
  from public.ihale_sorusu s
  where s.ihale_id = p_ihale_id
  order by s.soruldu desc, s.id;
end;
$$;

-- Hesap ve rol

create function public.hesap_durumu_degistir(p_profil_id uuid, p_durum text, p_not text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_not text := btrim(p_not, E' \t\r\n');
  v_profil public.profil%rowtype;
  v_ad text;
begin
  -- Kendi satırını kilitler. İki yönetici aynı anda birbirinin yetkisini alamaz.
  perform 1 from public.profil where id = (select auth.uid()) for share;
  if not ozel.yetkim_var('kullanici.yonet') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;
  if p_profil_id = (select auth.uid()) then
    raise exception 'Kendi hesabınızı değiştiremezsiniz.' using errcode = 'P0001', hint = 'G21';
  end if;

  select * into v_profil from public.profil where id = p_profil_id for update;
  if not found then
    raise exception 'Bu hesap artık yok.' using errcode = 'P0001', hint = 'G20';
  end if;
  if p_durum is null or p_durum not in ('onayli', 'askida') then
    raise exception 'Hesap yalnızca onaylanabilir veya askıya alınabilir.' using errcode = 'P0001', hint = 'G20';
  end if;
  if v_profil.durum = p_durum then
    raise exception 'Hesabın durumu zaten değişmiş, listeyi yenileyin.' using errcode = 'P0001', hint = 'G20';
  end if;
  if p_durum = 'askida' and coalesce(char_length(v_not), 0) not between 5 and 300 then
    raise exception 'Neden 5 ile 300 karakter arasında olmalıdır.' using errcode = 'P0001', hint = 'G20';
  end if;

  update public.profil
  set durum = p_durum,
      durum_notu = case when p_durum = 'askida' then v_not end
  where id = p_profil_id;

  select coalesce(k.ad, f.ad, v_profil.ad_soyad) into v_ad
  from (select p_profil_id as id) p
  left join public.kurum k on k.profil_id = p.id
  left join public.firma f on f.profil_id = p.id;

  if p_durum = 'askida' then
    perform ozel.kayit_yaz('hesap.askiya_al', null, v_ad || ' hesabını askıya aldı.');
  elsif v_profil.durum = 'beklemede' then
    perform ozel.kayit_yaz('hesap.onayla', null, v_ad || ' hesabını onayladı.');
    perform ozel.bildir(p_profil_id, null, 'hesap', 'Hesabınız onaylandı.');
  else
    perform ozel.kayit_yaz('hesap.askidan_cikar', null, v_ad || ' hesabını askıdan çıkardı.');
    perform ozel.bildir(p_profil_id, null, 'hesap', 'Hesabınız askıdan çıkarıldı.');
  end if;
end;
$$;

create function public.rol_degistir(p_profil_id uuid, p_rol text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_profil public.profil%rowtype;
  v_rol_adi text;
begin
  perform 1 from public.profil where id = (select auth.uid()) for share;
  if not ozel.yetkim_var('rol.yonet') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;
  if p_profil_id = (select auth.uid()) then
    raise exception 'Kendi rolünüzü değiştiremezsiniz.' using errcode = 'P0001', hint = 'G21';
  end if;

  select * into v_profil from public.profil where id = p_profil_id for update;
  if not found then
    raise exception 'Bu hesap artık yok.' using errcode = 'P0001', hint = 'G21';
  end if;
  if p_rol is null
    or p_rol not in ('denetci', 'yonetici')
    or v_profil.rol_kodu not in ('denetci', 'yonetici') then
    raise exception 'Yalnızca denetçi ile yönetici arasında geçiş yapılabilir.'
      using errcode = 'P0001', hint = 'G21';
  end if;
  if v_profil.rol_kodu = p_rol then
    raise exception 'Hesabın rolü zaten değişmiş, listeyi yenileyin.' using errcode = 'P0001', hint = 'G21';
  end if;

  update public.profil set rol_kodu = p_rol where id = p_profil_id;

  select ad into v_rol_adi from public.rol where kod = p_rol;
  perform ozel.kayit_yaz(
    'rol.degistir', null, v_profil.ad_soyad || ' hesabının rolünü ' || v_rol_adi || ' yaptı.'
  );
end;
$$;

-- G22: eşleşme tablosu docs/modules/role-management.md dosyasındadır.
create function public.rol_yetkisi_degistir(p_rol text, p_yetki text, p_acik boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_rol_adi text;
  v_yetki_adi text;
begin
  if not ozel.yetkim_var('rol.yonet') then
    raise exception 'Bu işlem için yetkiniz yok.' using errcode = '42501';
  end if;

  select ad into v_rol_adi from public.rol where kod = p_rol;
  select ad into v_yetki_adi from public.yetki where kod = p_yetki;
  if v_rol_adi is null or v_yetki_adi is null or p_acik is null then
    raise exception 'Rol veya yetki bulunamadı.' using errcode = 'P0001', hint = 'G22';
  end if;

  if p_acik then
    if not exists (
      select 1
      from (values
        ('ihale.oku', array['yonetici', 'kurum', 'firma', 'denetci']),
        ('firma.oku', array['yonetici', 'kurum', 'firma', 'denetci']),
        ('rapor.oku', array['yonetici', 'denetci']),
        ('kayit.oku', array['yonetici', 'denetci']),
        ('ihale.yaz', array['kurum']),
        ('soru.yanitla', array['kurum']),
        ('kazanan.sec', array['kurum']),
        ('soru.sor', array['firma']),
        ('teklif.ver', array['firma']),
        ('urun.yaz', array['firma']),
        ('takip.yaz', array['firma']),
        ('teklif.incele', array['kurum', 'denetci']),
        ('kullanici.yonet', array['yonetici']),
        ('rol.yonet', array['yonetici']),
        ('kategori.yonet', array['yonetici'])
      ) as e(yetki, roller)
      where e.yetki = p_yetki and p_rol = any (e.roller)
    ) then
      raise exception 'Bu yetki bu role verilemez.' using errcode = 'P0001', hint = 'G22';
    end if;
    insert into public.rol_yetki (rol_kodu, yetki_kodu)
    values (p_rol, p_yetki)
    on conflict do nothing;
    if found then
      perform ozel.kayit_yaz('yetki.ver', null, v_rol_adi || ' rolüne "' || v_yetki_adi || '" yetkisini verdi.');
    end if;
  else
    if p_rol = 'yonetici' and p_yetki in ('rol.yonet', 'kullanici.yonet') then
      raise exception 'Bu yetki kaldırılamaz. Kaldırılırsa kimse geri veremez.'
        using errcode = 'P0001', hint = 'G22';
    end if;
    delete from public.rol_yetki where rol_kodu = p_rol and yetki_kodu = p_yetki;
    if found then
      perform ozel.kayit_yaz(
        'yetki.kaldir', null, v_rol_adi || ' rolünden "' || v_yetki_adi || '" yetkisini kaldırdı.'
      );
    end if;
  end if;
end;
$$;

-- Tetikleyiciler

-- G20, G21: kayıt formunun gönderdiği role güvenilmez, durum her zaman beklemede başlar.
create function ozel.yeni_hesap() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_bilgi jsonb := coalesce(new.raw_user_meta_data, '{}');
  v_rol text := v_bilgi ->> 'rol';
  v_ad text := btrim(v_bilgi ->> 'kurulus_adi');
  v_sehir_id smallint;
begin
  if v_rol is null or v_rol not in ('kurum', 'firma', 'denetci') then
    raise exception 'Hesap türü kurum, firma veya denetçi olmalıdır.' using errcode = 'P0001', hint = 'G21';
  end if;

  insert into public.profil (id, rol_kodu, ad_soyad, eposta, vergi_no)
  values (
    new.id,
    v_rol,
    btrim(v_bilgi ->> 'ad_soyad'),
    new.email,
    case when v_rol <> 'denetci' then v_bilgi ->> 'vergi_no' end
  );
  insert into public.bildirim_tercihi (profil_id) values (new.id);

  if v_rol <> 'denetci' then
    v_sehir_id := (v_bilgi ->> 'sehir_id')::smallint;
  end if;
  if v_rol = 'kurum' then
    insert into public.kurum (profil_id, ad, sehir_id) values (new.id, v_ad, v_sehir_id);
  elsif v_rol = 'firma' then
    insert into public.firma (profil_id, ad, sehir_id) values (new.id, v_ad, v_sehir_id);
  end if;

  return new;
end;
$$;

create trigger yeni_hesap
after insert on auth.users
for each row execute function ozel.yeni_hesap();

-- Kategoride birden çok ürünü olan firma tek bildirim alır.
create function ozel.yeni_ihale_bildir() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform ozel.bildir(
    f.profil_id, new.id, 'yeni_ihale', k.ad || ' alanında yeni ihale: ' || new.baslik
  )
  from public.firma f
  join public.profil p on p.id = f.profil_id
  cross join public.kategori k
  where k.id = new.kategori_id
    and p.durum = 'onayli'
    and exists (
      select 1
      from public.urun u
      where u.firma_id = f.id and u.kategori_id = new.kategori_id
    );
  return null;
end;
$$;

create trigger yeni_ihale_bildir
after insert on public.ihale
for each row execute function ozel.yeni_ihale_bildir();

create function ozel.ihale_kaydi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    perform ozel.kayit_yaz('ihale.ekle', new.id, new.baslik || ' ihalesini açtı.');
  elsif tg_op = 'DELETE' then
    perform ozel.kayit_yaz('ihale.sil', null, old.baslik || ' ihalesini sildi.');
  elsif old.iptal_tarihi is null and new.iptal_tarihi is not null then
    perform ozel.kayit_yaz('ihale.iptal', new.id, new.baslik || ' ihalesini iptal etti.');
  else
    perform ozel.kayit_yaz('ihale.duzenle', new.id, new.baslik || ' ihalesini düzenledi.');
  end if;
  return null;
end;
$$;

create trigger ihale_kaydi
after insert or update or delete on public.ihale
for each row execute function ozel.ihale_kaydi();

create function ozel.katalog_kaydi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform ozel.kayit_yaz(
    tg_table_name || case tg_op when 'INSERT' then '.ekle' else '.duzenle' end,
    null,
    new.ad
      || case tg_table_name when 'kategori' then ' kategorisini' else ' ürün türünü' end
      || case tg_op when 'INSERT' then ' ekledi.' else ' düzenledi.' end
  );
  return null;
end;
$$;

create trigger kategori_kaydi
after insert or update on public.kategori
for each row execute function ozel.katalog_kaydi();

create trigger urun_turu_kaydi
after insert or update on public.urun_turu
for each row execute function ozel.katalog_kaydi();

-- Değişseydi kurum, başka alandan bir ürünle verilmiş teklif görürdü (G10).
create function ozel.urun_kategorisi_kilitli() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public.teklif t where t.urun_id = old.id) then
    raise exception 'Bu ürünle verilmiş teklif var, kategorisi değiştirilemez.'
      using errcode = 'P0001', hint = 'G10';
  end if;
  return new;
end;
$$;

create trigger urun_kategorisi_kilitli
before update of kategori_id on public.urun
for each row
when (old.kategori_id is distinct from new.kategori_id)
execute function ozel.urun_kategorisi_kilitli();

-- İzinler. Supabase public şemasındaki yeni fonksiyonu anon'a kendiliğinden açar.

revoke execute on all functions in schema public from public, anon, authenticated;
revoke execute on function
  ozel.yeni_hesap(),
  ozel.yeni_ihale_bildir(),
  ozel.ihale_kaydi(),
  ozel.katalog_kaydi(),
  ozel.urun_kategorisi_kilitli()
from public, anon, authenticated;

grant execute on function
  public.ihale_kaydet(uuid, text, text, integer, integer, integer, date, date, text[]),
  public.ihale_iptal(uuid, text),
  public.teklif_ver(uuid, uuid, bigint, integer, text, jsonb),
  public.teklif_geri_cek(uuid),
  public.teklif_sayisi(uuid),
  public.teklif_araligi(uuid),
  public.kazanan_sec(uuid, uuid, text),
  public.soru_sor(uuid, text),
  public.soru_yanitla(uuid, text),
  public.ihale_sorulari(uuid),
  public.hesap_durumu_degistir(uuid, text, text),
  public.rol_degistir(uuid, text),
  public.rol_yetkisi_degistir(text, text, boolean)
to authenticated;
