-- 0001: 20 tablo, kısıtlar ve dizinler. Tasarım: docs/04-database-design.md
-- Kısıt adları uygulamada hata mesajına çevrilir, adları değiştirilmez.
-- İzinler ve satır güvenliği 0003 dosyasındadır.

-- Kimlik ve yetki

create table public.rol (
  kod text primary key
    constraint rol_kod_gecerli check (kod in ('yonetici', 'kurum', 'firma', 'denetci')),
  ad text not null,
  aciklama text not null
);
comment on table public.rol is 'Kullanıcı rolleri. Yeni rol eklenmez.';

create table public.yetki (
  kod text primary key,
  ad text not null,
  modul text not null
);
comment on table public.yetki is 'Rollere verilebilecek yetkiler.';

create table public.rol_yetki (
  rol_kodu text not null references public.rol (kod),
  yetki_kodu text not null references public.yetki (kod),
  primary key (rol_kodu, yetki_kodu)
);
comment on table public.rol_yetki is 'Hangi rolün hangi yetkisi var (G22).';

create table public.profil (
  id uuid primary key references auth.users (id) on delete cascade,
  rol_kodu text not null references public.rol (kod),
  ad_soyad text not null
    constraint profil_ad_soyad_uzunlugu check (char_length(btrim(ad_soyad)) between 2 and 120),
  eposta text not null
    constraint profil_eposta_benzersiz unique,
  telefon text
    constraint profil_telefon_bicimi check (telefon ~ '^[0-9+ ]{10,20}$'),
  vergi_no text
    constraint profil_vergi_no_benzersiz unique
    constraint profil_vergi_no_bicimi check (vergi_no ~ '^[0-9]{10}$'),
  durum text not null default 'beklemede'
    constraint profil_durum_gecerli check (durum in ('beklemede', 'onayli', 'askida')),
  durum_notu text
    constraint profil_durum_notu_uzunlugu check (char_length(btrim(durum_notu)) between 5 and 300),
  olusturuldu timestamptz not null default now(),
  constraint profil_vergi_no_zorunlu
    check (rol_kodu not in ('kurum', 'firma') or vergi_no is not null)
);
comment on table public.profil is 'Her hesabın uygulama bilgisi: rolü, durumu ve iletişim bilgileri (G20, G21).';

create table public.sehir (
  id smallint primary key
    constraint sehir_plaka_kodu check (id between 1 and 81),
  ad text not null
    constraint sehir_ad_benzersiz unique
);
comment on table public.sehir is '81 il. Kimlik, plaka kodudur.';

create table public.kurum (
  id uuid primary key default gen_random_uuid(),
  profil_id uuid not null references public.profil (id)
    constraint kurum_profil_benzersiz unique,
  ad text not null
    constraint kurum_ad_uzunlugu check (char_length(btrim(ad)) between 2 and 120),
  sehir_id smallint not null references public.sehir (id),
  adres text not null default ''
    constraint kurum_adres_uzunlugu check (char_length(adres) <= 300),
  tanitim text not null default ''
    constraint kurum_tanitim_uzunlugu check (char_length(tanitim) <= 1000)
);
comment on table public.kurum is 'İhale açan hastaneler.';

create table public.firma (
  id uuid primary key default gen_random_uuid(),
  profil_id uuid not null references public.profil (id)
    constraint firma_profil_benzersiz unique,
  ad text not null
    constraint firma_ad_uzunlugu check (char_length(btrim(ad)) between 2 and 120),
  sehir_id smallint not null references public.sehir (id),
  tanitim text not null default ''
    constraint firma_tanitim_uzunlugu check (char_length(tanitim) <= 1000)
);
comment on table public.firma is 'Teklif veren medikal firmalar.';

-- Katalog

create table public.kategori (
  id smallint generated always as identity primary key,
  ad text not null
    constraint kategori_ad_benzersiz unique
    constraint kategori_ad_uzunlugu check (char_length(btrim(ad)) between 2 and 40),
  renk text not null
    constraint kategori_renk_bicimi check (renk ~ '^#[0-9A-Fa-f]{6}$'),
  gorsel text,
  aktif boolean not null default true
);
comment on table public.kategori is 'İhale ve ürün kategorileri. Silinmez, pasif yapılır (G3).';

create table public.urun_turu (
  id smallint generated always as identity primary key,
  kategori_id smallint not null references public.kategori (id),
  ad text not null
    constraint urun_turu_ad_uzunlugu check (char_length(btrim(ad)) between 2 and 60),
  birim text not null
    constraint urun_turu_birim_gecerli check (birim in ('çift', 'adet', 'kutu', 'şişe')),
  gorsel text,
  aktif boolean not null default true,
  constraint urun_turu_ad_benzersiz unique (kategori_id, ad),
  constraint urun_turu_kategori_benzersiz unique (id, kategori_id)
);
comment on table public.urun_turu is 'İhalede istenebilecek ürünlerin sabit listesi. Teklif aralığı buna göre hesaplanır.';

create table public.urun (
  id uuid primary key default gen_random_uuid(),
  firma_id uuid not null references public.firma (id),
  kategori_id smallint not null references public.kategori (id),
  ad text not null
    constraint urun_ad_uzunlugu check (char_length(btrim(ad)) between 2 and 120),
  aciklama text not null
    constraint urun_aciklama_uzunlugu check (char_length(btrim(aciklama)) between 1 and 500),
  olusturuldu timestamptz not null default now()
);
comment on table public.urun is 'Firmaların sattığı ürünler. Kategorisi, firmanın hangi ihaleye teklif verebileceğini belirler (G10).';

-- İhale

create table public.ihale (
  id uuid primary key default gen_random_uuid(),
  kurum_id uuid not null references public.kurum (id),
  kategori_id smallint not null,
  urun_turu_id smallint not null,
  baslik text not null
    constraint ihale_baslik_uzunlugu -- G1
      check (char_length(btrim(baslik, E' \t\r\n')) between 3 and 150),
  aciklama text not null
    constraint ihale_aciklama_uzunlugu -- G2
      check (char_length(btrim(aciklama, E' \t\r\n')) between 10 and 2000),
  miktar integer not null
    constraint ihale_miktar_siniri check (miktar between 1 and 1000000), -- G9
  yayin_tarihi date not null, -- G4
  son_tarih date not null, -- G4
  iptal_tarihi timestamptz,
  iptal_nedeni text
    constraint ihale_iptal_nedeni_uzunlugu
      check (char_length(btrim(iptal_nedeni, E' \t\r\n')) between 10 and 500),
  olusturuldu timestamptz not null default now(),
  constraint ihale_urun_turu_kategoride -- G9
    foreign key (urun_turu_id, kategori_id) references public.urun_turu (id, kategori_id),
  constraint ihale_tarih_sirasi check (son_tarih >= yayin_tarihi), -- G5
  constraint ihale_yil_araligi -- G8
    check (
      extract(year from yayin_tarihi) between 2000 and 2100
      and extract(year from son_tarih) between 2000 and 2100
    ),
  constraint ihale_iptal_nedeni_zorunlu -- G19
    check ((iptal_tarihi is null) = (iptal_nedeni is null))
);
comment on table public.ihale is 'Kurumların açtığı ihaleler. Durum kaydedilmez, tarihlerden hesaplanır.';

create table public.ihale_sarti (
  id uuid primary key default gen_random_uuid(),
  ihale_id uuid not null references public.ihale (id) on delete cascade,
  sira smallint not null
    constraint ihale_sarti_sira_siniri check (sira between 1 and 20),
  metin text not null
    constraint ihale_sarti_metin_uzunlugu
      check (char_length(btrim(metin, E' \t\r\n')) between 3 and 300),
  constraint ihale_sarti_sira_benzersiz unique (ihale_id, sira)
);
comment on table public.ihale_sarti is 'İhalenin madde madde teknik şartları (G23).';

create table public.ihale_sorusu (
  id uuid primary key default gen_random_uuid(),
  ihale_id uuid not null references public.ihale (id) on delete cascade,
  firma_id uuid not null references public.firma (id),
  soru text not null
    constraint ihale_sorusu_soru_uzunlugu
      check (char_length(btrim(soru, E' \t\r\n')) between 10 and 500),
  yanit text
    constraint ihale_sorusu_yanit_uzunlugu
      check (char_length(btrim(yanit, E' \t\r\n')) between 1 and 1000),
  soruldu timestamptz not null default now(),
  yanitlandi timestamptz,
  constraint ihale_sorusu_yanit_zamani check ((yanit is null) = (yanitlandi is null))
);
comment on table public.ihale_sorusu is 'İhaleye sorulan sorular. firma_id kimseye gösterilmez, tablo yalnızca fonksiyonlarla okunur (G24).';

create table public.favori_ihale (
  profil_id uuid not null references public.profil (id) on delete cascade,
  ihale_id uuid not null references public.ihale (id) on delete cascade,
  eklendi timestamptz not null default now(),
  primary key (profil_id, ihale_id)
);
comment on table public.favori_ihale is 'Firmaların takip ettiği ihaleler.';

-- Teklif

create table public.teklif (
  id uuid primary key default gen_random_uuid(),
  ihale_id uuid not null references public.ihale (id),
  firma_id uuid not null references public.firma (id),
  urun_id uuid not null references public.urun (id),
  birim_fiyat_kurus bigint not null
    constraint teklif_fiyat_siniri check (birim_fiyat_kurus between 1 and 1000000000), -- G12
  teslim_gunu smallint not null
    constraint teklif_teslim_gunu_siniri check (teslim_gunu between 1 and 365),
  aciklama text not null default ''
    constraint teklif_aciklama_uzunlugu check (char_length(aciklama) <= 1000),
  sonuc text not null default 'bekliyor'
    constraint teklif_sonuc_gecerli check (sonuc in ('bekliyor', 'kazandi', 'kaybetti')),
  verildi timestamptz not null default now(),
  guncellendi timestamptz not null default now(),
  constraint teklif_firma_tek_teklif unique (ihale_id, firma_id), -- G13
  constraint teklif_ihale_benzersiz unique (id, ihale_id)
);
comment on table public.teklif is 'Kapalı teklifler. Fiyat kuruştur. Kimin göreceğini teklif_oku kuralı belirler (G14, G15, G25).';

create table public.teklif_sart_yaniti (
  teklif_id uuid not null references public.teklif (id) on delete cascade,
  sart_id uuid not null references public.ihale_sarti (id),
  karsiliyor boolean not null,
  aciklama text not null default ''
    constraint teklif_sart_yaniti_aciklama_uzunlugu check (char_length(aciklama) <= 300),
  primary key (teklif_id, sart_id)
);
comment on table public.teklif_sart_yaniti is 'Teklifin her ihale şartına verdiği yanıt (G23).';

create table public.ihale_sonucu (
  ihale_id uuid primary key references public.ihale (id), -- G16: kazanan bir kez seçilir
  teklif_id uuid not null,
  gerekce text not null
    constraint ihale_sonucu_gerekce_uzunlugu
      check (char_length(btrim(gerekce, E' \t\r\n')) between 10 and 500),
  secildi timestamptz not null default now(),
  constraint ihale_sonucu_teklif_bu_ihalenin -- başka ihalenin teklifi kazanamaz
    foreign key (teklif_id, ihale_id) references public.teklif (id, ihale_id)
);
comment on table public.ihale_sonucu is 'Kurumun kazanan kararı ve gerekçesi (G16).';

-- Bildirim ve izleme

create table public.bildirim (
  id uuid primary key default gen_random_uuid(),
  profil_id uuid not null references public.profil (id) on delete cascade,
  ihale_id uuid references public.ihale (id) on delete cascade,
  tur text not null
    constraint bildirim_tur_gecerli
      check (tur in ('yeni_ihale', 'sonuc', 'soru', 'iptal', 'hesap')),
  metin text not null
    constraint bildirim_metin_uzunlugu check (char_length(metin) <= 300),
  okundu boolean not null default false,
  olusturuldu timestamptz not null default now()
);
comment on table public.bildirim is 'Uygulama içi bildirimler. Metinde fiyat ve rakip firma adı bulunmaz.';

create table public.bildirim_tercihi (
  profil_id uuid primary key references public.profil (id) on delete cascade,
  yeni_ihale boolean not null default true,
  sonuc boolean not null default true,
  soru boolean not null default true
);
comment on table public.bildirim_tercihi is 'Kullanıcının kapatabildiği bildirim türleri. İptal ve hesap bildirimi kapatılamaz.';

create table public.islem_kaydi (
  id uuid primary key default gen_random_uuid(),
  profil_id uuid references public.profil (id),
  yapan_adi text not null,
  islem text not null,
  ihale_id uuid references public.ihale (id) on delete set null,
  aciklama text not null
    constraint islem_kaydi_aciklama_uzunlugu check (char_length(aciklama) <= 300),
  zaman timestamptz not null default now()
);
comment on table public.islem_kaydi is 'Kimin ne zaman ne yaptığı. Değiştirilemez, silinemez, fiyat içermez (G26).';

-- Dizinler

create index ihale_son_tarih_dizini on public.ihale (son_tarih);
create index ihale_kategori_dizini on public.ihale (kategori_id);
create index ihale_kurum_dizini on public.ihale (kurum_id);
create index ihale_urun_turu_dizini on public.ihale (urun_turu_id);
create index teklif_firma_dizini on public.teklif (firma_id);
create index urun_firma_dizini on public.urun (firma_id);
create index urun_kategori_dizini on public.urun (kategori_id);
create index ihale_sorusu_ihale_dizini on public.ihale_sorusu (ihale_id);
create index bildirim_profil_dizini on public.bildirim (profil_id, okundu);
create index islem_kaydi_zaman_dizini on public.islem_kaydi (zaman);
create index profil_durum_dizini on public.profil (durum);
