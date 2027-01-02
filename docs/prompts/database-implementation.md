# Prompt: Veritabanı

| | |
|---|---|
| Faz | 2 |
| Ön koşul | [project-setup](project-setup.md) bitti. İki Supabase projesi açıldı: uygulama ve test |
| Dokümanlar | [02](../02-functional-requirements.md), [04](../04-database-design.md), [06](../06-authentication-authorization.md) |
| Karşılanan kurallar | G1-G5, G8-G26'nın veritabanı tarafı |
| Üretilen | `supabase/migrations/0001` - `0006`, `tool/ornek_veri.dart`, `test/backend/ortak.dart` ve ilk backend testleri |

Dosyalar sırayla çalıştırılır, önce test projesinde, sonra uygulama projesinde. Panelin SQL Editor'ü veya Supabase MCP sunucusu kullanılabilir. Bir dosyanın başarılı olduğu görülmeden sonraki çalıştırılmaz: 0003 atlanırsa 0004-0006 yine hatasız çalışır ama bütün tablolar herkese açık kalır. Her adım ayrı sohbette verilebilir.

## Bağlam

1. **Amaç ve kapsam:** Bütün verinin ve kuralların bulunduğu veritabanı. Uygulama değiştirilse bile kurallar bozulamaz.
2. **Veri modelleri:** Dart modelleri bu adımda yazılmaz.
3. **Tablolar:** `docs/04` içindeki 20 tablo.
4. **Ekranlar:** Yok.
5. **İşlemler ve iş kuralları:** `docs/04` "İşlem fonksiyonları" ve `docs/02`.
6. **Backend iletişimi:** Uygulama tabloları, iki görünümü ve `public` fonksiyonlarını kullanacak. `ozel` şeması API'ye açılmaz.
7. **Yetki:** `docs/06` "Veritabanı kuralları" tablosu birebir uygulanır.
8. **Hata ve doğrulama:** Kural `P0001` ve `hint` ile kural numarası, yetki `42501`.
9. **Diğer modüller:** Bütün modüller buna dayanır. Ad değişikliği hepsini bozar.
10. **Test senaryoları:** Adım 5'teki testler. Modül testleri kendi fazında yazılır.
11. **Kod standartları:** [common-rules](common-rules.md) "Güvenlik" bölümü.

## Adım 1: Tablolar

**Bitince:** Veritabanında bütün tablolar vardır ve bozuk veri kabul etmez. Henüz kimseye izin verilmemiştir.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `supabase/migrations/0001_tablolar.sql` | Yeni | 20 tablo, adlandırılmış kısıtlar, 11 dizin, tablo açıklamaları |

Tablolar yabancı anahtar sırasına göre oluşturulur:

| Sıra | Tablolar | Neden burada? |
|---|---|---|
| 1 | `rol`, `yetki`, `rol_yetki`, `profil` | Hesabın rolü ve yetkisi her şeyden önce gelir. `profil`, Supabase'in `auth.users` tablosuna bağlıdır |
| 2 | `sehir`, `kurum`, `firma` | Kuruluşlar profile ve şehre bağlı |
| 3 | `kategori`, `urun_turu`, `urun` | Ürün, firmaya ve kategoriye bağlı |
| 4 | `ihale`, `ihale_sarti`, `ihale_sorusu`, `favori_ihale` | İhale, kuruma ve ürün türüne bağlı |
| 5 | `teklif`, `teklif_sart_yaniti`, `ihale_sonucu` | Teklif, ihaleye, firmaya ve ürüne bağlı |
| 6 | `bildirim`, `bildirim_tercihi`, `islem_kaydi` | Olayları yazar, en son gelir |

### İş sırası

1. Tabloları yukarıdaki sırayla yaz, her tabloda önce sütunlar, sonra kısıtlar.
2. Kısıt adlarını `<tablo>_<alan>_<anlam>` biçiminde ver. Faz 3'te `hatalar.dart` Türkçe mesajı bu addan bulur.
3. Dizinleri ekle: süzülen ve yabancı anahtar olan sütunlar.
4. Dosyayı boş test projesinde çalıştır, sonra bozuk kayıtlarla dene.

### Verilecek prompt

```text
docs/04-database-design.md dosyasını baştan sona oku. supabase/migrations/0001_tablolar.sql dosyasını yaz.

YAPILACAKLAR
- "Tablolar" bölümündeki 20 tabloyu, belirtilen tür, zorunluluk, varsayılan değer, uzunluk,
  benzersizlik ve yabancı anahtarlarla oluştur. Bağımlılık sırasına uy.
- Metin uzunluklarını check ile sınırla. baslik ve aciklama için char_length(btrim(...)) kullan (G1, G2).
- ihale: miktar, tarih sırası ve yıl aralığı check ile (G5, G8, G9),
  (urun_turu_id, kategori_id) ikili yabancı anahtar (G9).
- teklif: birim_fiyat_kurus 1 ile 1000000000 arası (G12), benzersiz (ihale_id, firma_id) (G13).
- ihale_sonucu: birincil anahtar ihale_id, (teklif_id, ihale_id) ikili yabancı anahtar (G16).
- profil: kurum ve firma rolünde vergi_no zorunlu, 10 rakam.
- Kısıtlara okunur ad ver: ihale_miktar_siniri gibi. Uygulama hatayı bu addan tanıyacak.
- "Dizinler" bölümündekileri ekle.
- Her tablonun ne tuttuğunu comment on table ile yaz.

SINIRLAR
- Dokümanda olmayan tablo ve sütun ekleme.
- Bu dosyaya grant, policy, fonksiyon ve veri yazma.

BİTİNCE
Tablo sayısını ve dokümanla farkın olup olmadığını yaz.
```

### Kontrol

SQL Editor'de:

```
select count(*) from information_schema.tables
where table_schema = 'public' and table_type = 'BASE TABLE';
```

Beklenen sonuç 20. Ardından 1999 tarihli ve 0 miktarlı iki ihale eklemeyi dene. İkisi de kısıtın adıyla reddedilmelidir.

### Kabul ölçütleri

- [ ] Dosya boş projede hatasız çalışıyor.
- [ ] Table Editor'de 20 tablo var.
- [ ] Elle eklenen 1999 tarihli ve 0 miktarlı ihale reddediliyor.

## Adım 2: Yardımcılar ve güvenlik

**Bitince:** Her tablo kilitlidir ve yalnızca `docs/06` tablosunda yazan kadarı açıktır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `supabase/migrations/0002_yardimcilar.sql` | Yeni | `ozel` şeması ve 9 fonksiyon: `bugun`, `yetkim_var`, `kurumum`, `firmam`, `ihale_durumu`, `teklif_inceleyebilir`, `kucult`, `kayit_yaz`, `bildir` |
| `supabase/migrations/0003_guvenlik.sql` | Yeni | İzinlerin geri alınması, 20 tabloda satır güvenliği, tablo ve sütun izinleri, 35 satır kuralı |

Üç kilit birlikte çalışır:

| Kilit | Sorusu | Örnek |
|---|---|---|
| İzin (`grant`) | Bu rol bu tabloya hiç dokunabilir mi? | `teklif` tablosunda yalnızca okuma var, yazma fonksiyonla |
| Sütun izni | Hangi sütunu değiştirebilir? | `profil` tablosunda ad ve telefon değişir, rol değişmez |
| Satır kuralı (`policy`) | Hangi satırları görür? | Firma yalnızca kendi teklifini görür |

### İş sırası

1. `ozel` şemasını ve fonksiyonları yaz. Satır kuralları bunları çağıracağı için önce gelir.
2. Var olan izinleri ve yeni tablolara verilen varsayılan izinleri geri al.
3. Satır güvenliğini 20 tabloda aç. Kural yazılmamış tablo bu anda kimseye satır vermez.
4. İzinleri, sonra kuralları tablo tablo ver.
5. En kritik kuralı en son yeniden oku: `teklif_oku`. Firma kendi teklifini, `ozel.teklif_inceleyebilir` izin verirse kurum ve denetçi görür.

### Verilecek prompt

```text
docs/04 "Yardımcı fonksiyonlar" ile docs/06 dosyasının tamamını oku.
0002_yardimcilar.sql ve 0003_guvenlik.sql dosyalarını yaz.

0002_yardimcilar.sql
- ozel şemasını ve tablodaki 9 fonksiyonu oluştur.
- bugun(): (now() at time zone 'Europe/Istanbul')::date.
- yetkim_var, kurumum, firmam: hesap onaylı değilse false veya null döner (G20).
- teklif_inceleyebilir: teklif.incele yetkisi VE durum kapali VE (rol denetci VEYA ihale kurumunun
  kendisi). Yönetici ve iptal edilen ihale için her zaman false (G15, G19, G25).
- bildir: iptal ve hesap türünde tercihe bakmaz.
- authenticated rolüne ozel şemasında usage ve yalnızca satır kurallarının ve
  0005'teki görünümlerin çağırdığı fonksiyonlarda execute ver. kayit_yaz ve bildir için verme.

0003_guvenlik.sql
- 20 tablonun hepsinde satır güvenliğini aç.
- Önce anon ve authenticated rollerindeki bütün tablo izinlerini ve yeni tablolara verilen varsayılan
  izinleri (alter default privileges) geri al, sonra docs/06'daki tabloda yazanları ver. Sütun izinlerini aynen uygula: profil (ad_soyad, telefon),
  kurum (sehir_id, adres, tanitim), firma (sehir_id, tanitim), bildirim (okundu).
- anon yalnızca sehir okur.
- service_role için bütün tablolarda select, insert, update, delete ver.
- Her tablo ve işlem için ayrı policy yaz, adı <tablo>_<islem> olsun.
- auth.uid() ve sabit fonksiyonları (select ...) içinde çağır, satır başına yeniden çalışmasın.
- update policy'lerinde hem using hem with check yaz.

SINIRLAR
- using (true) yalnızca rol, yetki, rol_yetki ve sehir okumasında kullanılabilir.
- ihale_sorusu için policy yazma ve izin verme (G24).

BİTİNCE
Tablo tablo hangi izin ve kuralların yazıldığını docs/06 ile karşılaştıran bir tablo ver.
```

### Kontrol

SQL Editor'de, üç sorgu da boş dönmelidir:

```
-- satır güvenliği kapalı tablo
select relname from pg_class
where relnamespace = 'public'::regnamespace and relkind = 'r' and not relrowsecurity;

-- giriş yapmamış kullanıcının şehir dışında okuyabildiği tablo
select table_name from information_schema.role_table_grants
where grantee = 'anon' and table_schema = 'public' and table_name <> 'sehir';

-- teklif, sonuç ve kayıt tablolarına doğrudan yazma izni
select table_name, privilege_type from information_schema.role_table_grants
where grantee = 'authenticated' and privilege_type <> 'SELECT'
  and table_name in ('teklif', 'ihale_sonucu', 'islem_kaydi');
```

### Kabul ölçütleri

- [ ] Panelde Security Advisor, satır güvenliği kapalı tablo uyarısı vermiyor. Beklenen iki not: `ihale_sorusu` tablosunda kural yok (G24) ve işlem fonksiyonlarını giriş yapmış kullanıcı çağırabiliyor (tasarım böyle).
- [ ] `teklif`, `ihale_sonucu`, `islem_kaydi` için `authenticated` rolünde yalnızca `select` var.
- [ ] `ihale_sorusu` için hiç izin yok.

## Adım 3: İşlem fonksiyonları ve tetikleyiciler

**Bitince:** Kurallı bütün işlemler veritabanında çalışır. Uygulama değiştirilse bile G1-G26 bozulamaz.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `supabase/migrations/0004_islemler.sql` | Yeni | 13 işlem fonksiyonu, 5 tetikleyici fonksiyonu ve 6 tetikleyici |

| Grup | Fonksiyonlar | Kullanan modül |
|---|---|---|
| İhale | `ihale_kaydet`, `ihale_iptal` | [tender](tender.md) |
| Teklif | `teklif_ver`, `teklif_geri_cek`, `teklif_sayisi`, `teklif_araligi`, `kazanan_sec` | [bid](bid.md), [price-range](price-range.md) |
| Soru | `soru_sor`, `soru_yanitla`, `ihale_sorulari` | [tender-questions](tender-questions.md) |
| Hesap ve rol | `hesap_durumu_degistir`, `rol_degistir`, `rol_yetkisi_degistir` | [user-management](user-management.md), [role-management](role-management.md) |

| Tetikleyici | Çalıştığı an |
|---|---|
| `yeni_hesap` | Kayıt olunca `profil` ve kuruluş satırını açar |
| `yeni_ihale_bildir` | İhale açılınca ilgili firmalara bildirim yazar |
| `ihale_kaydi`, `kategori_kaydi`, `urun_turu_kaydi` | Değişiklikleri işlem kaydına yazar |
| `urun_kategorisi_kilitli` | Teklifte kullanılan ürünün kategorisini değiştirmez |

### İş sırası

Her fonksiyon aynı kalıpla yazılır:

1. Yetki ve sahiplik kontrolü. Geçmezse `42501`.
2. Satırı kilitleyerek oku, durumunu kontrol et.
3. Alan sınırlarını kontrol et. Geçmezse `P0001`, Türkçe mesaj ve kural numarası.
4. Yaz.
5. Bildirim ve işlem kaydı. Metinde fiyat ve rakip adı yok.
6. `execute` iznini `public` ve `anon` rollerinden al, `authenticated` rolüne ver.

Önce `ihale_kaydet`, sonra ona bağlı olan `teklif_ver` ve `kazanan_sec` yazılır. Tetikleyiciler en sona kalır.

### Verilecek prompt

```text
docs/02 iş kurallarını, docs/04 "İşlem fonksiyonları" ve "Tetikleyiciler" bölümlerini,
docs/modules/notification.md ve docs/modules/reporting.md içindeki bildirim metinleri ile işlem kodlarını oku.
0004_islemler.sql dosyasını yaz.

YAPILACAKLAR
- ana_sayfa_ozeti ve rapor_ozeti dışındaki 13 fonksiyonu yaz.
- teklif_ver ve kazanan_sec için docs/04'teki adımları aynı sırayla uygula.
- Her fonksiyonun ilk işi yetki ve sahiplik kontrolüdür. Kural mesajları Türkçe, hint'te kural numarası.
- ihale_kaydet: p_id doluysa ihale kullanıcının kurumunun ve durumu yakinda olmalı,
  kategori ve ürün türü değişmemeli (G18). Pasif kategori ve ürün türü reddedilir (G3).
- teklif_sayisi: ihale kullanıcının değilse 42501. Sıfır döndürme, sıfır da bilgidir (G14).
- ihale_sorulari: firma_id ve firma adını hiçbir biçimde döndürme (G24).
- rol_yetkisi_degistir: docs/modules/role-management.md içindeki eşleşme tablosuna ve
  kilitli iki yetkiye uy (G22).
- Kayıt tetikleyicisi: rolü raw_user_meta_data içinden al ama yalnızca kurum, firma, denetci kabul et.
  Durum her zaman beklemede. Alan adları: rol, ad_soyad, kurulus_adi, vergi_no, sehir_id (G21).
- Yeni ihale bildirimi: kategoride birden çok ürünü olan firma tek bildirim alır.
- Bütün fonksiyonlarda execute iznini public ve anon'dan al. Tetikleyici fonksiyonları ozel şemasında olsun.

SINIRLAR
- Bildirim ve kayıt metnine fiyat, teklif sayısı ve rakip firma adı yazma (G26, K6).
- when others ile hatayı yutma.

BİTİNCE
Her fonksiyon için: hangi yetkiye, hangi sahipliğe ve hangi kurallara baktığını tablo olarak yaz.
```

### Kontrol

```
select proname from pg_proc
where pronamespace = 'public'::regnamespace order by proname;

select proname from pg_proc
where pronamespace in ('public'::regnamespace, 'ozel'::regnamespace)
  and prosecdef and proconfig is null;
```

İlk sorgu 13 ad verir. İkincisi boş olmalıdır: `search_path` ayarı unutulan fonksiyonu bulur. Ayrıca dosyada `birim_fiyat` geçen her satır elle okunur.

### Kabul ölçütleri

- [ ] Dosya hatasız çalışıyor, 13 fonksiyon görünüyor.
- [ ] Her fonksiyonda yetki kontrolü ilk işlemlerde.
- [ ] Hiçbir metinde fiyat yok (dosyada `birim_fiyat` geçen satırlar elle incelendi).

## Adım 4: Görünümler, özetler ve sabit veri

**Bitince:** Uygulama listeleri tek istekle okuyabilir. Sabit veriler yüklüdür, kayıt formu için şehirler hazırdır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `supabase/migrations/0005_gorunumler.sql` | Yeni | `ihale_ozeti` ve `teklif_ozeti` görünümleri, `ana_sayfa_ozeti()` ve `rapor_ozeti()` fonksiyonları |
| `supabase/migrations/0006_sabit_veri.sql` | Yeni | 4 rol, 15 yetki, rol ve yetki eşleşmeleri, 81 il, 6 kategori, 18 ürün türü |

### İş sırası

1. `ihale_ozeti`: durum ve kalan gün burada hesaplanır, telefon saatine güvenilmez.
2. `teklif_ozeti`: toplam kuruş burada hesaplanır. `security_invoker` unutulursa bütün teklifler herkese açılır.
3. İki özet fonksiyonu. Rolü parametre almazlar, oturumdan bulurlar.
4. Sabit veri, tablolar arası sırayla: rol, yetki, eşleşme, şehir, kategori, ürün türü.

### Verilecek prompt

```text
docs/04 "Görünümler" ve "Sabit kategoriler" bölümlerini, docs/modules/dashboard.md ve
docs/modules/reporting.md dosyalarını, docs/06 yetki tablosunu oku.

0005_gorunumler.sql
- ihale_ozeti ve teklif_ozeti görünümlerini with (security_invoker = true) ile yaz.
- authenticated rolüne ikisinde select ver, anon'a verme.
- ana_sayfa_ozeti(): rolü oturumdan bul, yalnızca o rolün alanlarını döndür.
- rapor_ozeti(p_baslangic, p_bitis): ortalama teklif sayısını yalnızca kapanmış ve iptal
  edilmemiş ihalelerden hesapla. Firma adı ve tutar döndürme.

0006_sabit_veri.sql
- 4 rol, 15 yetki, docs/06'daki rol-yetki eşleşmeleri, 81 il (plaka koduyla), 6 kategori ve
  18 ürün türü (birimi ve görsel dosya adıyla).
- Yeniden çalıştırılınca hata vermesin: on conflict do nothing.
```

### Kontrol

```
select relname, reloptions from pg_class
where relkind = 'v' and relnamespace = 'public'::regnamespace;

select (select count(*) from public.rol) as rol,
       (select count(*) from public.yetki) as yetki,
       (select count(*) from public.sehir) as sehir,
       (select count(*) from public.kategori) as kategori,
       (select count(*) from public.urun_turu) as urun_turu;
```

İki görünümde de `security_invoker=true` yazar. Sayılar 4, 15, 81, 6 ve 18 çıkar. `0006` ikinci kez çalıştırılınca hata vermez.

### Kabul ölçütleri

- [ ] İki görünümde de `security_invoker` açık.
- [ ] 81 il, 6 kategori, 18 ürün türü, 15 yetki var.
- [ ] `rol_yetki` satırları `docs/06` tablosuyla aynı.

## Adım 5: Örnek veri ve güvenlik testleri

**Bitince:** İki projede de denenebilir hesaplar vardır ve gizliliğin çalıştığı testle kanıtlanmıştır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `tool/ornek_veri.dart` | Yeni | 7 hesap, 7 ürün, 8 ihale ve teklifleri. Aynı projede ikinci kez çalışmaz |
| `test/backend/ortak.dart` | Yeni | Role göre giriş (`giris`), yönetici istemcisi (`servis`), deneme ihalesi açma ve kapatma (`ihaleAc`, `kapat`), reddedilme kontrolü (`reddedilir`, `yetkisiz`), temizlik |
| `test/backend/hesap_test.dart` | Yeni | Kayıt, onaysız hesap, kendi ve başkasının hesabı, oturumsuz istek |
| `test/backend/gizlilik_test.dart` | Yeni | Firma, kurum, denetçi ve yöneticinin teklifte ne gördüğü |

### İş sırası

1. Örnek veri aracını yaz ve test projesinde çalıştır.
2. Ortak test adımlarını yaz. Deneme ihalesi, tarihi geriye alınarak kapatılır.
3. Önce hesap, sonra gizlilik testleri.
4. Testler geçince kuralı bilerek boz, testlerin kaldığını gör, geri al.
5. Aynı dosyaları sırayla uygulama projesinde çalıştır, sonra iki projeyi karşılaştır. Testler uygulama projesinde çalıştırılmaz.

### Verilecek prompt

```text
docs/04 "Örnek veri" ve docs/06 "Yetki testleri" bölümlerini oku.

1. tool/ornek_veri.dart
   - Kullanım: dart run tool/ornek_veri.dart env/test.json
   - package:supabase kullan (supabase_flutter düz Dart'ta çalışmaz).
   - Hesapları auth.admin.createUser ile oluştur, emailConfirm: true. Sonra service_role ile onayla.
   - Yönetici hesabını denetci olarak kaydedip rolünü service_role ile değiştir. Kayıt tetikleyicisi
     yönetici kabul etmez, tetikleyiciyi bunun için gevşetme.
   - Hesaplar zaten varsa hiçbir şey yapmadan bunu söyle.
   - Şifreyi ve anahtarı ekrana yazma.

2. test/backend/ortak.dart
   - env/test.json değerlerini String.fromEnvironment ile okur.
   - Bir role giriş yapmış SupabaseClient döndüren ve service_role istemcisi veren yardımcılar.
   - Benzersiz başlıklı deneme ihalesi açan, tarihini service_role ile değiştiren ve test sonunda
     temizleyen yardımcılar. İhale böyle kapatılır, beklemeye gerek kalmaz.

3. test/backend/hesap_test.dart ve test/backend/gizlilik_test.dart
   - docs/06 "Yetki testleri" bölümündeki her madde için en az bir test.
   - Test adında kural numarası yazsın: 'G14 rakip firma teklifi göremez'.

SINIRLAR
- TestWidgetsFlutterBinding.ensureInitialized çağırma, gerçek ağ isteklerini engeller.
- Testler birbirinin verisine dayanmasın.

ÇALIŞTIR
flutter test test/backend --dart-define-from-file=env/test.json --concurrency=1
```

### Kontrol

```
dart run tool/ornek_veri.dart env/test.json
flutter test test/backend --dart-define-from-file=env/test.json --concurrency=1
dart run tool/ornek_veri.dart env/yonetim.json
```

İki projede de çalıştırılıp sonucu karşılaştırılan sorgu:

```
select tablename, policyname, cmd, qual, with_check
from pg_policies where schemaname = 'public' order by 1, 2;
```

### Kabul ölçütleri

- [ ] Bütün backend testleri geçiyor.
- [ ] Bozma denemesi: test projesinde `teklif_oku` kuralı `using (true)` yapılınca gizlilik testleri kalıyor, geri alınınca geçiyor.
- [ ] Örnek veri uygulama projesine de yüklendi. Cerrahi eldiven için aralık 45, 48 ve 55 TL.
- [ ] İki projenin izinleri, kuralları ve fonksiyonları karşılaştırıldı, aynı çıktı.
