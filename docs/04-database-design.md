# 4. Veritabanı Tasarımı

PostgreSQL (Supabase), 20 tablo. Tablo ve sütun adları Türkçe, tekil ve Türkçe karaktersizdir. Kural numaraları [02-functional-requirements.md](02-functional-requirements.md) dosyasındadır.

## İlişkiler

```mermaid
erDiagram
    rol ||--o{ rol_yetki : "yetkileri"
    yetki ||--o{ rol_yetki : "verildiği roller"
    rol ||--o{ profil : "kullanıcıları"
    profil ||--o| kurum : "kurum hesabı"
    profil ||--o| firma : "firma hesabı"
    profil ||--|| bildirim_tercihi : "tercihi"
    profil ||--o{ bildirim : "alır"
    profil ||--o{ favori_ihale : "takip eder"
    profil ||--o{ islem_kaydi : "yapar"
    sehir ||--o{ kurum : "bulunduğu"
    sehir ||--o{ firma : "bulunduğu"
    kategori ||--o{ urun_turu : "içerir"
    kategori ||--o{ urun : "içerir"
    kategori ||--o{ ihale : "içerir"
    urun_turu ||--o{ ihale : "istenir"
    firma ||--o{ urun : "satar"
    kurum ||--o{ ihale : "açar"
    ihale ||--o{ ihale_sarti : "şartları"
    ihale ||--o{ ihale_sorusu : "soruları"
    ihale ||--o{ favori_ihale : "takip edilir"
    ihale ||--o{ teklif : "alır"
    ihale ||--o| ihale_sonucu : "sonuçlanır"
    ihale ||--o{ bildirim : "konusu"
    firma ||--o{ ihale_sorusu : "sorar"
    firma ||--o{ teklif : "verir"
    urun ||--o{ teklif : "sunulur"
    teklif ||--o{ teklif_sart_yaniti : "yanıtları"
    ihale_sarti ||--o{ teklif_sart_yaniti : "yanıtlanır"
    teklif ||--o| ihale_sonucu : "kazanır"
```

## Tablolar

Aksi yazmıyorsa her sütun `not null`, `uuid` anahtarların varsayılanı `gen_random_uuid()`, zaman sütunlarının varsayılanı `now()`'dır. `uuid` kullanılmasının nedeni gizliliktir: sıra numarası olsaydı aradaki boşluklardan kaç teklif verildiği tahmin edilebilirdi.

### Kimlik ve yetki

**1. `rol`**: kullanıcı rolleri

| Sütun | Tür | Not |
|---|---|---|
| kod | text, PK | `yonetici`, `kurum`, `firma`, `denetci` |
| ad | text | |
| aciklama | text | |

**2. `yetki`**: verilebilecek yetkiler

| Sütun | Tür | Not |
|---|---|---|
| kod | text, PK | Örneğin `ihale.yaz` |
| ad | text | Ekranda görünen ad |
| modul | text | E27'de gruplama için |

**3. `rol_yetki`**: hangi rolün hangi yetkisi var

| Sütun | Tür | Not |
|---|---|---|
| rol_kodu | text, FK `rol` | PK (rol_kodu, yetki_kodu) |
| yetki_kodu | text, FK `yetki` | |

**4. `profil`**: her hesabın uygulama bilgisi

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK, FK `auth.users` | Silinirse birlikte silinir |
| rol_kodu | text, FK `rol` | |
| ad_soyad | text | 2-120 karakter |
| eposta | text, benzersiz | Yönetici listesinde göstermek için kopyası |
| telefon | text, boş olabilir | En çok 20 karakter |
| vergi_no | text, boş olabilir, benzersiz | 10 rakam. Kurum ve firmada zorunlu, yönetici onaylarken bakar |
| durum | text | `beklemede` (varsayılan), `onayli`, `askida` |
| durum_notu | text, boş olabilir | Askıya alma nedeni |
| olusturuldu | timestamptz | |

**5. `sehir`**: 81 il

| Sütun | Tür | Not |
|---|---|---|
| id | smallint, PK | Plaka kodu |
| ad | text, benzersiz | |

**6. `kurum`**: hastane bilgisi

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| profil_id | uuid, FK `profil`, benzersiz | Bir hesap bir kurumdur |
| ad | text | 2-120 karakter |
| sehir_id | smallint, FK `sehir` | |
| adres | text | Varsayılan boş metin, en çok 300 |
| tanitim | text | Varsayılan boş metin, en çok 1000 |

**7. `firma`**: medikal firma bilgisi

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| profil_id | uuid, FK `profil`, benzersiz | |
| ad | text | 2-120 karakter |
| sehir_id | smallint, FK `sehir` | |
| tanitim | text | Varsayılan boş metin, en çok 1000 |

### Katalog

**8. `kategori`**

| Sütun | Tür | Not |
|---|---|---|
| id | smallint, PK, otomatik | |
| ad | text, benzersiz | 2-40 karakter |
| renk | text | `#0F6B70` biçiminde |
| gorsel | text, boş olabilir | `assets/gorsel/` içindeki dosya adı |
| aktif | boolean | Varsayılan `true`. Kategori silinmez, pasif yapılır |

**9. `urun_turu`**: ihalede istenebilecek ürünler

| Sütun | Tür | Not |
|---|---|---|
| id | smallint, PK, otomatik | |
| kategori_id | smallint, FK `kategori` | Benzersiz (kategori_id, ad) ve (id, kategori_id) |
| ad | text | 2-60 karakter |
| birim | text | çift, adet, kutu, şişe |
| gorsel | text, boş olabilir | |
| aktif | boolean | Varsayılan `true` |

Serbest metin değil liste olmasının nedeni: "eldiven" ile "cerrahi eldiven" farklı ürün sayılırsa teklif aralığı hesaplanamaz.

**10. `urun`**: firmanın sattığı ürünler

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| firma_id | uuid, FK `firma` | |
| kategori_id | smallint, FK `kategori` | |
| ad | text | 2-120 karakter |
| aciklama | text | 1-500 karakter |
| olusturuldu | timestamptz | |

### İhale

**11. `ihale`**

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| kurum_id | uuid, FK `kurum` | |
| kategori_id | smallint | FK (urun_turu_id, kategori_id) → `urun_turu` (id, kategori_id). G9'u veritabanı garanti eder |
| urun_turu_id | smallint | |
| baslik | text | G1, `btrim` sonrası uzunluk |
| aciklama | text | G2 |
| miktar | integer | G9 |
| yayin_tarihi | date | G8 |
| son_tarih | date | G5, G8 |
| iptal_tarihi | timestamptz, boş olabilir | Doluysa ihale iptaldir |
| iptal_nedeni | text, boş olabilir | 10-500 karakter |
| olusturuldu | timestamptz | |

**12. `ihale_sarti`**: madde madde teknik şartlar

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| ihale_id | uuid, FK `ihale`, birlikte silinir | Benzersiz (ihale_id, sira) |
| sira | smallint | 1-20 |
| metin | text | 3-300 karakter |

**13. `ihale_sorusu`**

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| ihale_id | uuid, FK `ihale`, birlikte silinir | |
| firma_id | uuid, FK `firma` | Kimseye gösterilmez (G24) |
| soru | text | 10-500 karakter |
| yanit | text, boş olabilir | 1-1000 karakter |
| soruldu | timestamptz | |
| yanitlandi | timestamptz, boş olabilir | |

**14. `favori_ihale`**: takip listesi

| Sütun | Tür | Not |
|---|---|---|
| profil_id | uuid, FK `profil`, birlikte silinir | PK (profil_id, ihale_id) |
| ihale_id | uuid, FK `ihale`, birlikte silinir | |
| eklendi | timestamptz | |

### Teklif

**15. `teklif`**

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| ihale_id | uuid, FK `ihale` | Benzersiz (ihale_id, firma_id): G13. Ayrıca benzersiz (id, ihale_id) |
| firma_id | uuid, FK `firma` | |
| urun_id | uuid, FK `urun` | Teklifte kullanılan ürün silinemez |
| birim_fiyat_kurus | bigint | 1 ile 1.000.000.000 arası (G12) |
| teslim_gunu | smallint | 1-365 |
| aciklama | text | Varsayılan boş metin, en çok 1000 |
| sonuc | text | `bekliyor` (varsayılan), `kazandi`, `kaybetti` |
| verildi | timestamptz | |
| guncellendi | timestamptz | |

Fiyat kuruş cinsinden tam sayıdır. PostgreSQL'in ondalık sayısı Dart'a `double` olarak geldiği için kuruş hatası çıkabilirdi.

**16. `teklif_sart_yaniti`**

| Sütun | Tür | Not |
|---|---|---|
| teklif_id | uuid, FK `teklif`, birlikte silinir | PK (teklif_id, sart_id) |
| sart_id | uuid, FK `ihale_sarti` | |
| karsiliyor | boolean | |
| aciklama | text | Varsayılan boş metin, en çok 300 |

**17. `ihale_sonucu`**: kazanan kararı

| Sütun | Tür | Not |
|---|---|---|
| ihale_id | uuid, PK, FK `ihale` | Birincil anahtar olduğu için kazanan bir kez seçilir (G16) |
| teklif_id | uuid | FK (teklif_id, ihale_id) → `teklif` (id, ihale_id). Başka ihalenin teklifi kazanamaz |
| gerekce | text | 10-500 karakter |
| secildi | timestamptz | |

`teklif.sonuc` ile aynı bilgiyi içerir gibi görünür ama okuyanları farklıdır: firma yalnızca kendi `sonuc` alanını, kurum ve denetçi bu tabloyu okur. İkisini de yalnızca `kazanan_sec` yazar.

### Bildirim ve izleme

**18. `bildirim`**

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| profil_id | uuid, FK `profil`, birlikte silinir | |
| ihale_id | uuid, FK `ihale`, birlikte silinir, boş olabilir | Dokununca açılacak ihale |
| tur | text | `yeni_ihale`, `sonuc`, `soru`, `iptal`, `hesap` |
| metin | text | En çok 300, fiyat ve rakip adı içermez |
| okundu | boolean | Varsayılan `false` |
| olusturuldu | timestamptz | |

**19. `bildirim_tercihi`**

| Sütun | Tür | Not |
|---|---|---|
| profil_id | uuid, PK, FK `profil`, birlikte silinir | |
| yeni_ihale, sonuc, soru | boolean | Varsayılan `true`. `iptal` ve `hesap` kapatılamaz |

**20. `islem_kaydi`**

| Sütun | Tür | Not |
|---|---|---|
| id | uuid, PK | |
| profil_id | uuid, FK `profil`, boş olabilir | |
| yapan_adi | text | Kaydın yazıldığı andaki ad |
| islem | text | Örneğin `ihale.iptal` |
| ihale_id | uuid, FK `ihale`, silinince boşalır, boş olabilir | |
| aciklama | text | En çok 300, fiyat içermez |
| zaman | timestamptz | |

### Dizinler

`ihale` (son_tarih), (kategori_id), (kurum_id), (urun_turu_id); `teklif` (firma_id); `urun` (firma_id), (kategori_id); `ihale_sorusu` (ihale_id); `bildirim` (profil_id, okundu); `islem_kaydi` (zaman); `profil` (durum).

## Yardımcı fonksiyonlar (`ozel` şeması)

Bu şema API'ye açılmaz. Güvenlik kuralları ve işlem fonksiyonları kullanır. Hepsi `security definer set search_path = ''` ile yazılır.

| Fonksiyon | Döndürdüğü |
|---|---|
| `bugun()` | Türkiye saatine göre bugünün tarihi |
| `yetkim_var(kod)` | Hesap onaylıysa ve rolünde bu yetki varsa `true` |
| `kurumum()`, `firmam()` | Onaylı hesabın kurum veya firma kimliği, yoksa `null` |
| `ihale_durumu(yayin, son, iptal)` | `iptal`, `yakinda`, `acik`, `kapali` |
| `teklif_inceleyebilir(ihale_id)` | `teklif.incele` yetkisi var, ihale kapalı ve kullanıcı ya ihalenin kurumu ya da denetçi |
| `hesap_onayli(profil_id)` | Hesabın durumu `onayli` ise `true`. Firmaların kime görüneceğini belirler. G20 |
| `firma_adi(firma_id)`, `urun_adi(urun_id)` | `teklif_ozeti` için ad. Firma sonradan askıya alınsa da teklifi görebilen adı da görür |
| `kucult(metin)` | Türkçe küçük harf: `lower(translate(metin, 'Iİ', 'ıi'))` |
| `kayit_yaz(islem, ihale_id, aciklama)` | `islem_kaydi` satırı ekler. Oturum yoksa (örnek veri, test) yapan adı "Sistem" olur |
| `bildir(profil_id, ihale_id, tur, metin)` | Tercih açıksa `bildirim` satırı ekler |

## İşlem fonksiyonları (`public` şeması)

Uygulama bunları `rpc` ile çağırır. Hepsi önce yetkiye bakar, yetki yoksa `42501` döner. Kural bozulursa `raise exception '<Türkçe mesaj>' using errcode = 'P0001', hint = '<kural no>'` döner. `execute` izni `public` ve `anon` rollerinden alınır, yalnızca `authenticated` rolüne verilir.

| Fonksiyon | Yetki | Yaptığı |
|---|---|---|
| `ihale_kaydet(p_id, p_baslik, p_aciklama, p_kategori_id, p_urun_turu_id, p_miktar, p_yayin_tarihi, p_son_tarih, p_sartlar text[])` | `ihale.yaz` | `p_id` boşsa ekler, doluysa günceller. İhaleyi ve şartlarını birlikte yazar. G1-G5, G8, G9, G18 |
| `ihale_iptal(p_ihale_id, p_neden)` | `ihale.yaz` | Açık ihaleyi iptal eder, teklif verenlere ve takip edenlere aynı metni gönderir. G19 |
| `teklif_ver(p_ihale_id, p_urun_id, p_birim_fiyat_kurus, p_teslim_gunu, p_aciklama, p_sart_yanitlari jsonb)` | `teklif.ver` | Aşağıda |
| `teklif_geri_cek(p_ihale_id)` | `teklif.ver` | Kendi teklifini siler. G11 |
| `teklif_sayisi(p_ihale_id)` | `ihale.yaz` | Kendi ihalesinin teklif sayısı. Sahibi değilse `42501`. G14, G15 |
| `teklif_araligi(p_ihale_id)` | `teklif.ver` | `alt`, `orta`, `ust` (kuruş) ve `teklif_sayisi`. Veri azsa satır dönmez. G17 |
| `kazanan_sec(p_ihale_id, p_teklif_id, p_gerekce)` | `kazanan.sec` | Aşağıda |
| `soru_sor(p_ihale_id, p_soru)` | `soru.sor` | Açık ihaleye soru ekler, kuruma bildirir. G24 |
| `soru_yanitla(p_soru_id, p_yanit)` | `soru.yanitla` | Kendi ihalesindeki soruyu, ihale kapanana kadar bir kez yanıtlar ve soran firmaya bildirir |
| `ihale_sorulari(p_ihale_id)` | `ihale.oku` | `id, soru, yanit, soruldu, yanitlandi, benim`. Firma kimliği dönmez. G24 |
| `hesap_durumu_degistir(p_profil_id, p_durum, p_not)` | `kullanici.yonet` | Onaylar, askıya alır, askıdan çıkarır. Kendi hesabı olamaz. G20, G21 |
| `rol_degistir(p_profil_id, p_rol)` | `rol.yonet` | Yalnızca `denetci` ile `yonetici` arasında. G21 |
| `rol_yetkisi_degistir(p_rol, p_yetki, p_acik)` | `rol.yonet` | `rol_yetki` satırını ekler veya siler. G22 |
| `ana_sayfa_ozeti()` | Onaylı hesap | Role göre sayılar, `jsonb` ([dashboard](modules/dashboard.md)) |
| `rapor_ozeti(p_baslangic, p_bitis)` | `rapor.oku` | Rapor sayıları, `jsonb` ([reporting](modules/reporting.md)) |

### `teklif_ver` adımları

1. `teklif.ver` yetkisi ve `firmam()` var mı?
2. İhaleyi `for share` ile oku. Böylece aynı anda iptal edilen ihaleye teklif yazılmaz.
3. Durum `acik` mı? (G11)
4. Firmanın bu kategoride ürünü var mı ve `p_urun_id` bunlardan biri mi? (G10)
5. Fiyat, teslim günü ve açıklama sınırları uygun mu? (G12)
6. İhalenin her şartına tam bir yanıt var mı, başka ihalenin şartı var mı? (G23)
7. `insert ... on conflict (ihale_id, firma_id) do update` (G13), sonra şart yanıtlarını yenile.
8. `teklif.ver` veya `teklif.degistir` kaydı yaz. Fiyat yazma (G26).

### `kazanan_sec` adımları

1. `kazanan.sec` yetkisi var mı, ihale kullanıcının kurumunun mu?
2. Durum `kapali` mı ve daha önce kazanan seçilmemiş mi? (G16)
3. Teklif bu ihalenin mi, gerekçe 10-500 karakter mi?
4. `ihale_sonucu` satırını ekle, kazananın `sonuc` alanını `kazandi`, diğerlerini `kaybetti` yap.
5. Her firmaya yalnızca kendi sonucunu bildir. Kazananın adı ve fiyatı yazılmaz.
6. `kazanan.sec` kaydı yaz.

### `teklif_araligi` hesabı

Aynı ürün türünün, son 12 ayda kapanmış ve iptal edilmemiş ihalelerindeki birim fiyatlar sıralanır. `percentile_disc(0.25)`, `(0.50)`, `(0.75)` alınır. Bu, web sürümündeki "oran × teklif sayısı, küsurat yukarı" sırasının aynısıdır.

Örnek: 40, 42, 45, 48, 50, 55, 60 TL ve 5.000 çift için alt 42 TL (210.000 TL), orta 48 TL (240.000 TL), üst 55 TL (275.000 TL).

## Tetikleyiciler

| Olay | Yaptığı |
|---|---|
| `auth.users` satırı eklenince | Kayıt formundaki bilgilerle `profil`, `kurum` veya `firma`, `bildirim_tercihi` oluşturur. Rol yalnızca `kurum`, `firma` veya `denetci` olabilir (G21) |
| `ihale` eklenince | O kategoride ürünü olan onaylı firmalara bildirim |
| `ihale` eklenince, değişince, silinince | İşlem kaydı. `iptal_tarihi` dolduysa `ihale.iptal`, diğer değişiklikte `ihale.duzenle` |
| `kategori`, `urun_turu` eklenince, değişince | İşlem kaydı |
| `urun` kategorisi değişince | Ürün bir teklifte kullanıldıysa değişikliği reddeder |

## Görünümler

İkisi de `with (security_invoker = true)` ile oluşturulur. Bu yazılmazsa görünüm satır güvenliğini atlar ve bütün teklifler herkese açılır.

- **`ihale_ozeti`**: `ihale` ile kurum adı, şehrin kimliği ve adı, kategori adı ve rengi, ürün adı, birim, görsel, `durum`, `kalan_gun`, `takipte` ve `arama_metni` (başlık, kurum, ürün, açıklama; `ozel.kucult` uygulanmış).
- **`teklif_ozeti`**: `teklif` ile ihale başlığı, durumu ve son tarihi, kurum adı, miktar, birim, firma adı, ürün adı ve `toplam_kurus` (miktar × birim fiyat).

## Dosyalar

`supabase/migrations/` içindedir ve bu sırayla çalıştırılır:

| Dosya | İçerik |
|---|---|
| `0001_tablolar.sql` | 20 tablo, kısıtlar, dizinler |
| `0002_yardimcilar.sql` | `ozel` şeması |
| `0003_guvenlik.sql` | `grant` ve satır güvenliği kuralları ([06](06-authentication-authorization.md)) |
| `0004_islemler.sql` | İşlem fonksiyonları ve tetikleyiciler |
| `0005_gorunumler.sql` | Görünümler, `ana_sayfa_ozeti`, `rapor_ozeti` |
| `0006_sabit_veri.sql` | Roller, yetkiler, 81 il, 6 kategori, 18 ürün türü |
| `0007_firma_gorunurlugu.sql` | Onaylanmamış ve askıdaki firmaların gizlenmesi |
| `0008_canli_bildirim.sql` | `bildirim` tablosunun Realtime yayınına eklenmesi |

Uygulanmış bir dosya değiştirilmez, düzeltme yeni numaralı dosyayla yapılır.

## Sabit kategoriler ve ürün türleri

| Kategori | Renk | Ürün türleri (birim) |
|---|---|---|
| Cerrahi Malzeme | `#0F6B70` | Cerrahi eldiven (çift), Ameliyat önlüğü (adet), Dikiş ipliği (kutu) |
| Tıbbi Cihaz | `#1F5A9C` | Tansiyon aleti (adet), Hasta monitörü (adet), Ateş ölçer (adet) |
| Laboratuvar | `#6A3F9C` | Biyokimya kiti (kutu), Santrifüj cihazı (adet), Kan alma tüpü (kutu) |
| İlaç | `#2C7038` | Ağrı kesici (kutu), Serum fizyolojik (şişe), Antibiyotik (kutu) |
| Sarf Malzemesi | `#9A4D08` | Cerrahi maske (kutu), Serum seti (adet), Enjektör (kutu) |
| Hastane Mobilyası | `#A3305A` | Hasta yatağı (adet), Sedye (adet), Tekerlekli sandalye (adet) |

## Örnek veri

`tool/ornek_veri.dart`, secret anahtarla çalışır ve şunları oluşturur:

- 7 onaylı hesap: `yonetici`, `denetci`, `kurum1`, `kurum2`, `firma1`, `firma2`, `firma3`. E-postaları `firma1@ornek.test` biçimindedir. Şifreleri `env/yonetim.json` veya `env/test.json` dosyasından okur, koda yazılmaz.
- Üç firmaya web sürümündeki 7 ürün.
- Cerrahi eldiven ve Tansiyon aleti için ikişer kapanmış ihale. Her birine üç firma teklif vermiştir, böylece teklif aralığı ilk günden görünür.
- Bir yakında, iki açık, bir kapanmış ama kazananı seçilmemiş ihale. Sonuncusuna da üç firma teklif vermiştir ve dört şartı vardır, böylece karşılaştırma ve kazanan seçimi denenebilir.

Cerrahi eldiven için geçmiş fiyatlar 42, 48, 55, 50, 45, 60 TL'dir. 5.000 çiftlik ihalede beklenen aralık: 225.000, 240.000, 275.000 TL.
