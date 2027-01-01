# 3. Teknik Mimari

## Teknolojiler

Sürümler 30 Aralık 2026'da kontrol edildi.

| Parça | Seçim | Sürüm |
|---|---|---|
| Uygulama | Flutter, Dart | 3.50.4, 3.14.4 |
| Arayüz | `material_ui` | ^1.14.0 |
| Durum yönetimi | `flutter_riverpod` | ^3.5.0 |
| Gezinme | `go_router` | ^18.2.1 |
| Backend istemcisi | `supabase_flutter` | ^2.18.6 |
| Tarih ve sayı biçimi | `intl` | ^0.20.2 |
| Backend | Supabase: PostgreSQL, Auth, Realtime | Bulut, ücretsiz plan |
| Test | `flutter_test`, `integration_test`, `supabase` (yalnızca test ve araçlar için) | |

Grafikler için paket eklenmez. Raporlardaki çubuklar `widgets/cubuk_grafik.dart` ile çizilir.

### Neden Supabase, neden Firebase değil?

| İhtiyaç | Supabase | Firebase |
|---|---|---|
| 20 ilişkili tablo | PostgreSQL, yabancı anahtar ve kısıtlar hazır | Firestore'da ilişki ve benzersizlik elle kurulur |
| "Kurum tutarı ancak son tarihten sonra görür" | Satır güvenliği kuralı | Güvenlik kuralıyla yapılabilir |
| Kurumun teklif sayısını, firmanın fiyat aralığını görmesi ama teklifleri görememesi | Veritabanı fonksiyonu | Cloud Functions gerekir, o da ücretli Blaze planına geçmeyi ister |
| Kazanan seçince bütün teklifleri birlikte güncellemek | Tek fonksiyon, tek işlem | Cloud Functions gerekir |

Ödev duyurusu ilişkisel ve uzaktan erişilebilir bir backend'e izin veriyor.

### Sürümden kaynaklanan dikkat noktaları

Yapay zekâ araçları eski sürümlerin koduyla eğitildiği için bu dördünü sık yanlış yazar:

1. Flutter 3.50'de `package:flutter/material.dart` kullanımdan kalktı. Her dosya `package:material_ui/material_ui.dart` kullanır.
2. `Supabase.initialize` içinde `anonKey` yerine `publishableKey` yazılır.
3. `supabase_flutter` 2'de `order()` varsayılan olarak büyükten küçüğe sıralar. `ascending:` her zaman açıkça yazılır.
4. Riverpod 3 hata veren sağlayıcıyı kendiliğinden yeniden dener. `ProviderScope(retry: (sayi, hata) => null)` ile kapatılır, yoksa yetki hatası defalarca tekrarlanır.

Supabase tarafında: yeni tablonun API'ye kendiliğinden açılıp açılmadığı projenin ayarına bağlıdır. Bu projelerde açılıyordu: `anon` dahil bütün rollere bütün izinler veriliyordu. Bu yüzden `0003_guvenlik.sql` önce izinleri ve bu varsayılanı geri alır, sonra her tablo için gerekeni `grant` ile verir. Yeni tabloda `grant` yazılmazsa `42501 permission denied` hatası gelir.

## Katmanlar

```mermaid
flowchart LR
    E[screens ve widgets] --> P[providers]
    P --> R[repositories]
    P --> S[services]
    R --> S
    S --> B[(Supabase)]
```

| Klasör | Görevi | Yapmaması gereken |
|---|---|---|
| `core/` | Tema, yönlendirme, hata türleri, biçimleme, form doğrulama | Veri çekmek |
| `models/` | Değişmez veri sınıfları, `fromJson` | Supabase'i veya arayüzü bilmek |
| `services/` | Supabase bağlantısı, giriş, canlı bildirim akışı | İş kuralı içermek |
| `repositories/` | Tablo, görünüm ve fonksiyon çağrıları, JSON'dan modele çeviri | Durum tutmak |
| `providers/` | Ekranın durumu, listeyi yenileme | Tablo adı bilmek |
| `screens/` | Ekranlar | Repository veya Supabase çağırmak |
| `widgets/` | Birden çok ekranın kullandığı parçalar | Veri çekmek |

Bir katman yalnızca sağındakini çağırır. Böylece testte repository yerine sahtesi konabilir.

## Klasör yapısı

```
docs/                    PDD dokümanları
  modules/               modül gereksinimleri
  prompts/               yapay zekâya verilen prompt'lar ve günlük
  ekran-goruntuleri/     README'deki görüntüler
lib/
  main.dart              başlangıç
  uygulama.dart          MaterialApp ve yönlendirici
  core/                  tema, router, hatalar, bicim, dogrulama, yetkiler, ortam
  models/
  services/
  repositories/
  providers/
  screens/               giris, ana_sayfa, ihale, teklif, firma, profil, bildirim, yonetim, denetim
  widgets/
supabase/migrations/     veritabanı: tablolar, güvenlik, fonksiyonlar, sabit veri
tool/ornek_veri.dart     örnek hesapları ve ihaleleri oluşturur
tool/testler.dart        bütün testleri çalıştırır, kapsamı yazar
assets/gorsel/           ürün fotoğrafları (web projesinden)
env/                     bağlantı ayarları, repoya girmez
test/birim/              iş mantığı testleri
test/widget/             ekran testleri
test/backend/            gerçek Supabase'e karşı kural ve yetki testleri
test/destek/             testlerin ortak adımları ve sahteleri
integration_test/        emülatörde uçtan uca testler
```

## Bir isteğin yolu

Firma teklif verirken:

1. `TeklifFormuScreen` alanları `core/dogrulama.dart` ile kontrol eder. Amaç hızlı uyarıdır.
2. `teklifFormuProvider`, `TeklifRepository.ver(...)` metodunu çağırır.
3. Repository, `teklif_ver` veritabanı fonksiyonunu çağırır.
4. Fonksiyon bütün kuralları yeniden kontrol eder. Asıl karar buradadır.
5. Kural bozulduysa fonksiyon Türkçe mesajı ve kural numarasını döner. Repository bunu `KuralHatasi` yapar, ekran mesajı gösterir.
6. Kabul edildiyse ilgili sağlayıcılar yenilenir.

## Veri yazmanın iki yolu

| Yol | Ne zaman? | Örnek |
|---|---|---|
| Tabloya doğrudan yazma ve satır güvenliği | Tek tablo, kural "bu satır benim mi?" kadar basit | Ürün ekleme, profil düzenleme, takip |
| Veritabanı fonksiyonu | Birden çok tablo veya tarih ve durum kuralı var | Teklif verme, ihale kaydetme, kazanan seçme |

İkinci gruptaki tablolara uygulamanın doğrudan yazma izni yoktur.

## Hata yönetimi

`core/hatalar.dart` Supabase'den gelen her hatayı dört türden birine çevirir. Ekranlar yalnızca bunları tanır.

| Tür | Ne zaman? | Kullanıcı ne görür? |
|---|---|---|
| `KuralHatasi` | Fonksiyon kuralı reddetti (`P0001`) veya kısıt bozuldu (`23xxx`) | Kuralın Türkçe mesajı |
| `YetkiHatasi` | `42501` | "Bu işlem için yetkiniz yok." |
| `BaglantiHatasi` | İnternet yok, açık bağlantı koptu veya zaman aşımı | "Bağlantı kurulamadı. İnternetinizi kontrol edip yeniden deneyin." ve Yeniden dene düğmesi |
| `BeklenmeyenHata` | Diğerleri | "Bir sorun oluştu, yeniden deneyin." |

Satır güvenliği, yetkisiz `update` ve `delete` için hata vermez, sıfır satır etkiler. Bu yüzden repository her güncelleme ve silmede `.select()` ile dönen satırı kontrol eder, boşsa `YetkiHatasi` fırlatır.

## Ortam ayarları

- `env/uygulama.json`: `SUPABASE_URL` ve `SUPABASE_PUBLISHABLE_KEY`. Uygulama `--dart-define-from-file` ile okur.
- `env/yonetim.json`: uygulama projesinin adresi, secret anahtarı ve örnek hesapların şifresi. Yalnızca `tool/ornek_veri.dart` okur.
- `env/test.json`: test projesinin adresi, iki anahtarı ve örnek hesapların şifresi. `test/backend/` ve `integration_test/` okur.
- Secret anahtar bütün güvenlik kurallarını atlar. Yalnızca `test/backend/`, `integration_test/` ve `tool/` kullanır, `lib/` içinde asla geçmez.
- Üç dosya da `.gitignore` içindedir. Repoda yalnızca içi boş `env/*.ornek.json` örnekleri bulunur.

İki ayrı Supabase projesi kullanılır: biri uygulama, biri testler için. Ücretsiz plan iki etkin projeye izin verir.

## Kod kuralları

Yapay zekânın ve bizim uyduğumuz kurallar tek yerdedir: [prompts/common-rules.md](prompts/common-rules.md)
