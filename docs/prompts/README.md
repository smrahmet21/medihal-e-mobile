# Prompt'lar

Bu klasör yapay zekâya verilen komutları içerir. Her prompt önceden yazılmış gereksinimlere dayanır, sohbette akla gelen komutla kod üretilmez.

## Kullanım sırası

| Sıra | Prompt | Faz | Adım | Üretilen |
|---|---|---|---|---|
| 0 | [common-rules](common-rules.md) | Hepsi | - | Her oturumda geçerli kurallar |
| 1 | [project-setup](project-setup.md) | 1 | 3 | Flutter projesi, ayarlar, görseller |
| 2 | [database-implementation](database-implementation.md) | 2 | 5 | 20 tablo, güvenlik, fonksiyonlar, örnek veri |
| 3 | [app-shell](app-shell.md) | 3 | 3 | Tema, gezinme, ortak parçalar, hata yönetimi |
| 4 | [authentication](authentication.md) | 3 | 2 | E01-E03, oturum |
| 5 | [product-catalog](product-catalog.md) | 4, 7 | 3 | E08, E09, E19, E20, sonra E28 |
| 6 | [profile-settings](profile-settings.md) | 4 | 2 | E11-E14 |
| 7 | [tender](tender.md) | 5 | 3 | E05, E06, E15, E16, E24 |
| 8 | [bid](bid.md) | 6 | 4 | E17, E18, E21-E23 |
| 9 | [price-range](price-range.md) | 6 | 2 | Teklif aralığı |
| 10 | [user-management](user-management.md) | 7 | 2 | E25, E26 |
| 11 | [role-management](role-management.md) | 7 | 2 | E27 |
| 12 | [notification](notification.md) | 8 | 2 | E10, canlı bildirim |
| 13 | [dashboard](dashboard.md) | 8 | 1 | E04 |
| 14 | [tender-questions](tender-questions.md) | 8 | 1 | E07 |
| 15 | [reporting](reporting.md) | 8 | 2 | E29, E30 |
| 16 | [testing](testing.md) | 9 | 4 | Eksik testler, uçtan uca testler, APK |

Toplam 41 adım vardır. Her adımın hangi dosyaları ürettiği kendi dosyasındaki "Çıktılar" tablosundadır.

## Hangi klasörü hangi prompt doldurur?

| Klasör | Bitince içinde ne var? | Hangi prompt'lardan? |
|---|---|---|
| `lib/core/` | 7 dosya: ortam, biçim, doğrulama, hatalar, tema, yetkiler, yönlendirme | `ortam.dart` project-setup, diğerleri app-shell |
| `lib/models/` | 24 dosya | Her modül kendi modelini ekler |
| `lib/services/` | 3 dosya: bağlantı, giriş, canlı bildirim | authentication, notification |
| `lib/repositories/` | 12 dosya | Her modül kendi sorgularını ekler |
| `lib/providers/` | 13 dosya | Her modül kendi durumunu ekler |
| `lib/screens/` | 30 ekran, 9 klasörde | authentication'dan reporting'e kadar bütün modüller |
| `lib/widgets/` | 27 ortak parça | İlk sekizi app-shell, diğerleri ilk ihtiyaç duyan modül |
| `supabase/migrations/` | 8 SQL dosyası | 0001-0006 database-implementation, 0007 serbest prompt, 0008 notification |
| `test/birim/`, `test/widget/`, `test/backend/` | 45 test dosyası | Her modül kendi testini getirir, testing eksikleri tamamlar |
| `integration_test/` | 3 akış ve ortak adımları | testing |

Dosyası olmayan, sohbette verilen prompt'ların çıktıları:

| Günlük satırı | İstenen | Çıkan dosyalar |
|---|---|---|
| 1 | Plan ve dokümanlar | `docs/`, `CLAUDE.md`, `.gitignore` |
| 15 | Testlerin ortak düzeni | `test/destek/`, `test/README.md`, `tool/testler.dart`, `dart_test.yaml` |
| 23 | Onaysız firmaların gizlenmesi | `supabase/migrations/0007_firma_gorunurlugu.sql`, `lib/repositories/firma_repository.dart` içinde değişiklik |
| 45 | Teslim hazırlığı | `README.md`, `docs/ekran-goruntuleri/` |
| 46 | Uygulama simgesi | `android/app/src/main/res/` içindeki simgeler |
| 47 | Prompt dosyalarının ayrıntısı | `docs/prompts/` içindeki çıktı tabloları, iş sıraları ve kontroller |

## Bir prompt nasıl kullanılır?

```mermaid
flowchart TD
    A[Modül dokümanını oku] --> B[Bağlam bölümünü ve adımın prompt'unu ver]
    B --> C[Kodu incele, analyze ve testleri çalıştır]
    C --> D{Kabul ölçütleri sağlandı mı?}
    D -- Hayır --> E{Neden?}
    E -- Prompt veya doküman eksik --> F[Önce dokümanı düzelt]
    F --> B
    E -- Yapay zekâ uymadı --> G[Hangi kurala uymadığını yazıp yeniden iste]
    G --> C
    D -- Evet --> H[Günlüğe yaz, faz bitince commit at]
```

1. Yeni bir sohbet aç. Claude Code ortak kuralları kendisi okur.
2. Prompt dosyasındaki "Bağlam" bölümünü ve adımın tamamını ver: çıktı tablosu, iş sırası ve kutu. Claude Code'da şunu yazmak yeter: `docs/prompts/bid.md dosyasını oku ve yalnızca Adım 1'i uygula.`
3. Gelen dosyaları çıktı tablosuyla karşılaştır. Eksik dosya varsa iste, tabloda olmayan dosya açıldıysa nedenini sor.
4. "Kontrol" bölümündeki komutları çalıştır, kabul ölçütlerine kendin bak. Yapay zekânın "tamamlandı" demesi yeterli değildir.
5. [prompt-log.md](prompt-log.md) dosyasına satır ekle. Commit, fazın bütün adımları bitince atılır.
6. Sonraki adıma geç.

Elle küçük düzeltme yapılabilir. Aynı hata ikinci kez çıkarsa düzeltme koda değil, [common-rules.md](common-rules.md) dosyasına da yazılır.

## Prompt dosyasının yapısı

Her modül prompt'u aynı düzendedir:

1. **Başlık tablosu:** faz, ön koşul, karşıladığı işlev ve kurallar, üretilen dosyalar.
2. **Bağlam:** ödev duyurusunda istenen 11 başlık.

| No | Başlık |
|---|---|
| 1 | Amaç ve kapsam |
| 2 | Veri modelleri |
| 3 | Tablolar |
| 4 | Ekranlar |
| 5 | İşlemler ve iş kuralları |
| 6 | Backend iletişimi |
| 7 | Yetki |
| 8 | Hata ve doğrulama |
| 9 | Diğer modüller |
| 10 | Test senaryoları |
| 11 | Kod standartları |

3. **Adımlar:** her adım tek seferde verilecek büyüklüktedir ve şu bölümlerden oluşur.

| Bölüm | Ne söyler? |
|---|---|
| Bitince | Adım bitince çalışan şey, bir iki cümle |
| Çıktılar | Gelecek dosyalar. "Yeni" ilk kez yazılır, "Genişler" var olan dosyaya eklenir, "Geçici" sonra silinir, "Aynı kalır" değişmez |
| İş sırası | Dosyaların hangi sırayla yazılacağı ve nedeni |
| Verilecek prompt | Yapay zekâya verilen metin |
| Kontrol | Çalıştırılacak komutlar ve uygulamada görülecek sonuç |
| Kabul ölçütleri | Adımın bitmiş sayılması için sağlanması gerekenler |

Ortak test dosyaları (`test/destek/`, `test/backend/ortak.dart`) ve testlerdeki küçük eklemeler çıktı tablolarında ayrıca yazılmaz. Prompt yeniden kullanılabilsin diye ölçütlerin kutuları boş bırakılır, sonuçları günlükte yazar.

"Verilecek prompt" kutuları uygulama yazılırken kullanılan metinlerdir, sonradan düzeltilenler günlükte yazar. Çıktılar, İş sırası ve Kontrol bölümleri uygulama bittikten sonra, üretilen dosyalara ve git geçmişine bakılarak eklendi.

Aynı bilgi iki yerde tutulmaz. Kuralın metni `docs/02` dosyasında, ekranın ayrıntısı modül dokümanında durur, prompt bunlara numarayla başvurur. Adımlardaki küçük tablolar sonucu kontrol etmek içindir, fark çıkarsa asıl doküman geçerlidir.

## Commit mesajı

Her fazın sonunda bir commit atılır. Mesajda prompt'un adı ve adımı yazar, böylece hangi kodun hangi prompt'tan çıktığı geçmişten görülür:

```
Faz 6: Kapalı teklif, teklif aralığı ve kazanan seçimi

[bid adım 1] Teklif Formu
[price-range adım 1] Teklif aralığı kartı

Testler: 791 yerel, 161 backend
```
