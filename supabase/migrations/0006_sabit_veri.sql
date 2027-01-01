-- 0006: roller, yetkiler, iller, kategoriler ve ürün türleri.
-- Yetki eşleşmeleri docs/06-authentication-authorization.md tablosuyla aynıdır.
-- Yeniden çalıştırılırsa hata vermez, ama yöneticinin kaldırdığı yetkileri geri ekler.

insert into public.rol (kod, ad, aciklama) values
  ('yonetici', 'Yönetici', 'Hesapları onaylar, rolleri ve kategorileri yönetir. Teklif tutarlarını göremez.'),
  ('kurum', 'Kurum', 'İhale açar, kapanınca teklifleri karşılaştırır ve kazananı seçer.'),
  ('firma', 'Firma', 'Ürünlerini tanıtır ve ihalelere kapalı teklif verir.'),
  ('denetci', 'Denetçi', 'İhaleleri, kapanmış teklifleri ve işlem kayıtlarını inceler, hiçbir şeyi değiştiremez.')
on conflict do nothing;

insert into public.yetki (kod, ad, modul) values
  ('ihale.oku', 'İhaleleri ve soruları görme', 'İhale'),
  ('ihale.yaz', 'İhale açma ve düzenleme', 'İhale'),
  ('takip.yaz', 'İhaleyi takip etme', 'İhale'),
  ('soru.sor', 'İhaleye soru sorma', 'Soru'),
  ('soru.yanitla', 'Soruları yanıtlama', 'Soru'),
  ('teklif.ver', 'Teklif verme ve değiştirme', 'Teklif'),
  ('teklif.incele', 'Kapanmış ihalenin tekliflerini görme', 'Teklif'),
  ('kazanan.sec', 'Kazananı seçme', 'Teklif'),
  ('firma.oku', 'Firmaları ve ürünlerini görme', 'Firma ve ürün'),
  ('urun.yaz', 'Kendi ürünlerini yönetme', 'Firma ve ürün'),
  ('kullanici.yonet', 'Hesapları onaylama ve askıya alma', 'Yönetim'),
  ('rol.yonet', 'Rol ve yetkileri yönetme', 'Yönetim'),
  ('kategori.yonet', 'Kategori ve ürün türlerini yönetme', 'Yönetim'),
  ('kayit.oku', 'İşlem kayıtlarını görme', 'İzleme'),
  ('rapor.oku', 'Raporları görme', 'İzleme')
on conflict do nothing;

insert into public.rol_yetki (rol_kodu, yetki_kodu) values
  ('yonetici', 'ihale.oku'),
  ('yonetici', 'firma.oku'),
  ('yonetici', 'kullanici.yonet'),
  ('yonetici', 'rol.yonet'),
  ('yonetici', 'kategori.yonet'),
  ('yonetici', 'kayit.oku'),
  ('yonetici', 'rapor.oku'),
  ('kurum', 'ihale.oku'),
  ('kurum', 'ihale.yaz'),
  ('kurum', 'soru.yanitla'),
  ('kurum', 'teklif.incele'),
  ('kurum', 'kazanan.sec'),
  ('kurum', 'firma.oku'),
  ('firma', 'ihale.oku'),
  ('firma', 'soru.sor'),
  ('firma', 'teklif.ver'),
  ('firma', 'urun.yaz'),
  ('firma', 'takip.yaz'),
  ('firma', 'firma.oku'),
  ('denetci', 'ihale.oku'),
  ('denetci', 'teklif.incele'),
  ('denetci', 'firma.oku'),
  ('denetci', 'kayit.oku'),
  ('denetci', 'rapor.oku')
on conflict do nothing;

insert into public.sehir (id, ad) values
  (1, 'Adana'), (2, 'Adıyaman'), (3, 'Afyonkarahisar'), (4, 'Ağrı'), (5, 'Amasya'),
  (6, 'Ankara'), (7, 'Antalya'), (8, 'Artvin'), (9, 'Aydın'), (10, 'Balıkesir'),
  (11, 'Bilecik'), (12, 'Bingöl'), (13, 'Bitlis'), (14, 'Bolu'), (15, 'Burdur'),
  (16, 'Bursa'), (17, 'Çanakkale'), (18, 'Çankırı'), (19, 'Çorum'), (20, 'Denizli'),
  (21, 'Diyarbakır'), (22, 'Edirne'), (23, 'Elazığ'), (24, 'Erzincan'), (25, 'Erzurum'),
  (26, 'Eskişehir'), (27, 'Gaziantep'), (28, 'Giresun'), (29, 'Gümüşhane'), (30, 'Hakkâri'),
  (31, 'Hatay'), (32, 'Isparta'), (33, 'Mersin'), (34, 'İstanbul'), (35, 'İzmir'),
  (36, 'Kars'), (37, 'Kastamonu'), (38, 'Kayseri'), (39, 'Kırklareli'), (40, 'Kırşehir'),
  (41, 'Kocaeli'), (42, 'Konya'), (43, 'Kütahya'), (44, 'Malatya'), (45, 'Manisa'),
  (46, 'Kahramanmaraş'), (47, 'Mardin'), (48, 'Muğla'), (49, 'Muş'), (50, 'Nevşehir'),
  (51, 'Niğde'), (52, 'Ordu'), (53, 'Rize'), (54, 'Sakarya'), (55, 'Samsun'),
  (56, 'Siirt'), (57, 'Sinop'), (58, 'Sivas'), (59, 'Tekirdağ'), (60, 'Tokat'),
  (61, 'Trabzon'), (62, 'Tunceli'), (63, 'Şanlıurfa'), (64, 'Uşak'), (65, 'Van'),
  (66, 'Yozgat'), (67, 'Zonguldak'), (68, 'Aksaray'), (69, 'Bayburt'), (70, 'Karaman'),
  (71, 'Kırıkkale'), (72, 'Batman'), (73, 'Şırnak'), (74, 'Bartın'), (75, 'Ardahan'),
  (76, 'Iğdır'), (77, 'Yalova'), (78, 'Karabük'), (79, 'Kilis'), (80, 'Osmaniye'),
  (81, 'Düzce')
on conflict do nothing;

insert into public.kategori (ad, renk, gorsel) values
  ('Cerrahi Malzeme', '#0F6B70', 'cerrahi-eldiven.jpg'),
  ('Tıbbi Cihaz', '#1F5A9C', 'hasta-monitoru.jpg'),
  ('Laboratuvar', '#6A3F9C', 'santrifuj-cihazi.jpg'),
  ('İlaç', '#2C7038', 'agri-kesici.jpg'),
  ('Sarf Malzemesi', '#9A4D08', 'cerrahi-maske.jpg'),
  ('Hastane Mobilyası', '#A3305A', 'hasta-yatagi.jpg')
on conflict do nothing;

insert into public.urun_turu (kategori_id, ad, birim, gorsel)
select k.id, u.ad, u.birim, u.gorsel
from (values
  (1, 'Cerrahi Malzeme', 'Cerrahi eldiven', 'çift', 'cerrahi-eldiven.jpg'),
  (2, 'Cerrahi Malzeme', 'Ameliyat önlüğü', 'adet', 'ameliyat-onlugu.jpg'),
  (3, 'Cerrahi Malzeme', 'Dikiş ipliği', 'kutu', 'dikis-ipligi.jpg'),
  (4, 'Tıbbi Cihaz', 'Tansiyon aleti', 'adet', 'tansiyon-aleti.jpg'),
  (5, 'Tıbbi Cihaz', 'Hasta monitörü', 'adet', 'hasta-monitoru.jpg'),
  (6, 'Tıbbi Cihaz', 'Ateş ölçer', 'adet', 'ates-olcer.jpg'),
  (7, 'Laboratuvar', 'Biyokimya kiti', 'kutu', 'biyokimya-kiti.jpg'),
  (8, 'Laboratuvar', 'Santrifüj cihazı', 'adet', 'santrifuj-cihazi.jpg'),
  (9, 'Laboratuvar', 'Kan alma tüpü', 'kutu', 'kan-alma-tupu.jpg'),
  (10, 'İlaç', 'Ağrı kesici', 'kutu', 'agri-kesici.jpg'),
  (11, 'İlaç', 'Serum fizyolojik', 'şişe', 'serum-fizyolojik.jpg'),
  (12, 'İlaç', 'Antibiyotik', 'kutu', 'antibiyotik.jpg'),
  (13, 'Sarf Malzemesi', 'Cerrahi maske', 'kutu', 'cerrahi-maske.jpg'),
  (14, 'Sarf Malzemesi', 'Serum seti', 'adet', 'serum-seti.jpg'),
  (15, 'Sarf Malzemesi', 'Enjektör', 'kutu', 'enjektor.jpg'),
  (16, 'Hastane Mobilyası', 'Hasta yatağı', 'adet', 'hasta-yatagi.jpg'),
  (17, 'Hastane Mobilyası', 'Sedye', 'adet', 'sedye.jpg'),
  (18, 'Hastane Mobilyası', 'Tekerlekli sandalye', 'adet', 'tekerlekli-sandalye.jpg')
) as u(sira, kategori, ad, birim, gorsel)
join public.kategori k on k.ad = u.kategori
order by u.sira
on conflict do nothing;
