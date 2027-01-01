-- 0003: izinler ve satır güvenliği. Kaynak: docs/06-authentication-authorization.md
-- Üç kilit: tablo izni (grant), sütun izni, satır kuralı (policy).

-- Supabase yeni tabloya anon ve authenticated için bütün izinleri kendiliğinden verir.
-- Önce hepsi geri alınır. İkinci komut, sonradan eklenecek tabloların açık kalmasını önler.

revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
alter default privileges for role postgres in schema public
  revoke all on tables from anon, authenticated;
alter default privileges for role postgres in schema public
  revoke all on sequences from anon, authenticated;

-- Örnek veri ve testler
grant select, insert, update, delete on all tables in schema public to service_role;

-- Satır güvenliği

alter table public.rol enable row level security;
alter table public.yetki enable row level security;
alter table public.rol_yetki enable row level security;
alter table public.profil enable row level security;
alter table public.sehir enable row level security;
alter table public.kurum enable row level security;
alter table public.firma enable row level security;
alter table public.kategori enable row level security;
alter table public.urun_turu enable row level security;
alter table public.urun enable row level security;
alter table public.ihale enable row level security;
alter table public.ihale_sarti enable row level security;
alter table public.ihale_sorusu enable row level security;
alter table public.favori_ihale enable row level security;
alter table public.teklif enable row level security;
alter table public.teklif_sart_yaniti enable row level security;
alter table public.ihale_sonucu enable row level security;
alter table public.bildirim enable row level security;
alter table public.bildirim_tercihi enable row level security;
alter table public.islem_kaydi enable row level security;

-- Herkese açık sabit tablolar. Kayıt formu şehirleri giriş yapmadan okur.

grant select on public.sehir to anon, authenticated;
create policy sehir_oku on public.sehir
  for select to anon, authenticated using (true);

grant select on public.rol, public.yetki, public.rol_yetki to authenticated;
create policy rol_oku on public.rol
  for select to authenticated using (true);
create policy yetki_oku on public.yetki
  for select to authenticated using (true);
create policy rol_yetki_oku on public.rol_yetki
  for select to authenticated using (true);

-- profil: sütun izni olmasaydı kullanıcı kendi satırında rolünü değiştirebilirdi (G21).

grant select, update (ad_soyad, telefon) on public.profil to authenticated;
create policy profil_oku on public.profil
  for select to authenticated
  using (id = (select auth.uid()) or (select ozel.yetkim_var('kullanici.yonet')));
create policy profil_guncelle on public.profil
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- kurum ve firma: ad değişmez, yönetici hesabı o ada bakarak onaylar.

grant select, update (sehir_id, adres, tanitim) on public.kurum to authenticated;
create policy kurum_oku on public.kurum
  for select to authenticated
  using (profil_id = (select auth.uid()) or (select ozel.yetkim_var('ihale.oku')));
create policy kurum_guncelle on public.kurum
  for update to authenticated
  using (profil_id = (select auth.uid()))
  with check (profil_id = (select auth.uid()));

grant select, update (sehir_id, tanitim) on public.firma to authenticated;
create policy firma_oku on public.firma
  for select to authenticated
  using (profil_id = (select auth.uid()) or (select ozel.yetkim_var('firma.oku')));
create policy firma_guncelle on public.firma
  for update to authenticated
  using (profil_id = (select auth.uid()))
  with check (profil_id = (select auth.uid()));

-- Katalog

grant select, insert, update on public.kategori, public.urun_turu to authenticated;
create policy kategori_oku on public.kategori
  for select to authenticated using ((select ozel.yetkim_var('ihale.oku')));
create policy kategori_ekle on public.kategori
  for insert to authenticated with check ((select ozel.yetkim_var('kategori.yonet')));
create policy kategori_guncelle on public.kategori
  for update to authenticated
  using ((select ozel.yetkim_var('kategori.yonet')))
  with check ((select ozel.yetkim_var('kategori.yonet')));

create policy urun_turu_oku on public.urun_turu
  for select to authenticated using ((select ozel.yetkim_var('ihale.oku')));
create policy urun_turu_ekle on public.urun_turu
  for insert to authenticated with check ((select ozel.yetkim_var('kategori.yonet')));
create policy urun_turu_guncelle on public.urun_turu
  for update to authenticated
  using ((select ozel.yetkim_var('kategori.yonet')))
  with check ((select ozel.yetkim_var('kategori.yonet')));

grant select, insert, update, delete on public.urun to authenticated;
create policy urun_oku on public.urun
  for select to authenticated using ((select ozel.yetkim_var('firma.oku')));
create policy urun_ekle on public.urun
  for insert to authenticated
  with check (firma_id = (select ozel.firmam()) and (select ozel.yetkim_var('urun.yaz')));
create policy urun_guncelle on public.urun
  for update to authenticated
  using (firma_id = (select ozel.firmam()) and (select ozel.yetkim_var('urun.yaz')))
  with check (firma_id = (select ozel.firmam()) and (select ozel.yetkim_var('urun.yaz')));
create policy urun_sil on public.urun
  for delete to authenticated
  using (firma_id = (select ozel.firmam()) and (select ozel.yetkim_var('urun.yaz')));

-- İhale: ekleme ve güncelleme yalnızca ihale_kaydet ve ihale_iptal ile.

grant select, delete on public.ihale to authenticated;
create policy ihale_oku on public.ihale
  for select to authenticated using ((select ozel.yetkim_var('ihale.oku')));
create policy ihale_sil on public.ihale -- G18
  for delete to authenticated
  using (
    kurum_id = (select ozel.kurumum())
    and (select ozel.yetkim_var('ihale.yaz'))
    and ozel.ihale_durumu(yayin_tarihi, son_tarih, iptal_tarihi) = 'yakinda'
  );

grant select on public.ihale_sarti to authenticated;
create policy ihale_sarti_oku on public.ihale_sarti
  for select to authenticated using ((select ozel.yetkim_var('ihale.oku')));

-- ihale_sorusu: izin ve kural bilerek yok. Tablo okunsaydı soran firma görünürdü (G24).

grant select, insert, delete on public.favori_ihale to authenticated;
create policy favori_ihale_oku on public.favori_ihale
  for select to authenticated
  using (profil_id = (select auth.uid()) and (select ozel.yetkim_var('takip.yaz')));
create policy favori_ihale_ekle on public.favori_ihale
  for insert to authenticated
  with check (profil_id = (select auth.uid()) and (select ozel.yetkim_var('takip.yaz')));
create policy favori_ihale_sil on public.favori_ihale
  for delete to authenticated
  using (profil_id = (select auth.uid()) and (select ozel.yetkim_var('takip.yaz')));

-- Teklif: projenin en önemli kuralı (G14, G15, G19, G25). Yazma yalnızca fonksiyonlarla.

grant select on public.teklif to authenticated;
create policy teklif_oku on public.teklif
  for select to authenticated
  using (firma_id = (select ozel.firmam()) or ozel.teklif_inceleyebilir(ihale_id));

-- Alt sorgu teklif tablosunun kendi satır kuralından geçer.
grant select on public.teklif_sart_yaniti to authenticated;
create policy teklif_sart_yaniti_oku on public.teklif_sart_yaniti
  for select to authenticated
  using (exists (select 1 from public.teklif t where t.id = teklif_id));

-- Firma bu tabloyu okuyamaz, kendi sonucunu teklif.sonuc alanında görür (G16).
grant select on public.ihale_sonucu to authenticated;
create policy ihale_sonucu_oku on public.ihale_sonucu
  for select to authenticated using (ozel.teklif_inceleyebilir(ihale_id));

-- Bildirim

grant select, delete, update (okundu) on public.bildirim to authenticated;
create policy bildirim_oku on public.bildirim
  for select to authenticated using (profil_id = (select auth.uid()));
create policy bildirim_guncelle on public.bildirim
  for update to authenticated
  using (profil_id = (select auth.uid()))
  with check (profil_id = (select auth.uid()));
create policy bildirim_sil on public.bildirim
  for delete to authenticated using (profil_id = (select auth.uid()));

grant select, update on public.bildirim_tercihi to authenticated;
create policy bildirim_tercihi_oku on public.bildirim_tercihi
  for select to authenticated using (profil_id = (select auth.uid()));
create policy bildirim_tercihi_guncelle on public.bildirim_tercihi
  for update to authenticated
  using (profil_id = (select auth.uid()))
  with check (profil_id = (select auth.uid()));

-- G26: teklif kaydı ihale kapanana kadar, iptal edildiyse hiçbir zaman görünmez.

grant select on public.islem_kaydi to authenticated;
create policy islem_kaydi_oku on public.islem_kaydi
  for select to authenticated
  using (
    (select ozel.yetkim_var('kayit.oku'))
    and (
      islem not like 'teklif.%'
      or exists (
        select 1
        from public.ihale i
        where i.id = ihale_id
          and ozel.ihale_durumu(i.yayin_tarihi, i.son_tarih, i.iptal_tarihi) = 'kapali'
      )
    )
  );
