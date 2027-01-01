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

Kabul ölçütleri:

- [ ] Dosya boş projede hatasız çalışıyor.
- [ ] Table Editor'de 20 tablo var.
- [ ] Elle eklenen 1999 tarihli ve 0 miktarlı ihale reddediliyor.

## Adım 2: Yardımcılar ve güvenlik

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

Kabul ölçütleri:

- [ ] Panelde Security Advisor, satır güvenliği kapalı tablo uyarısı vermiyor. Beklenen iki not: `ihale_sorusu` tablosunda kural yok (G24) ve işlem fonksiyonlarını giriş yapmış kullanıcı çağırabiliyor (tasarım böyle).
- [ ] `teklif`, `ihale_sonucu`, `islem_kaydi` için `authenticated` rolünde yalnızca `select` var.
- [ ] `ihale_sorusu` için hiç izin yok.

## Adım 3: İşlem fonksiyonları ve tetikleyiciler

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

Kabul ölçütleri:

- [ ] Dosya hatasız çalışıyor, 13 fonksiyon görünüyor.
- [ ] Her fonksiyonda yetki kontrolü ilk işlemlerde.
- [ ] Hiçbir metinde fiyat yok (dosyada `birim_fiyat` geçen satırlar elle incelendi).

## Adım 4: Görünümler, özetler ve sabit veri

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

Kabul ölçütleri:

- [ ] İki görünümde de `security_invoker` açık.
- [ ] 81 il, 6 kategori, 18 ürün türü, 15 yetki var.
- [ ] `rol_yetki` satırları `docs/06` tablosuyla aynı.

## Adım 5: Örnek veri ve güvenlik testleri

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

Kabul ölçütleri:

- [ ] Bütün backend testleri geçiyor.
- [ ] Bozma denemesi: test projesinde `teklif_oku` kuralı `using (true)` yapılınca gizlilik testleri kalıyor, geri alınınca geçiyor.
- [ ] Örnek veri uygulama projesine de yüklendi. Cerrahi eldiven için aralık 45, 48 ve 55 TL.
- [ ] İki projenin izinleri, kuralları ve fonksiyonları karşılaştırıldı, aynı çıktı.
