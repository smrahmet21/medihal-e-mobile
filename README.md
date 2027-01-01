# MEDİHAL-E Mobil

Hastanelerin ihale açtığı, medikal firmaların kapalı teklif verdiği Flutter uygulaması. Firmalar birbirinin teklifini göremez, geçmiş ihalelere göre hesaplanan bir teklif aralığı önerisi alır. [MEDİHAL-E web uygulamasının](https://github.com/smrahmet21/medihal-e) mobil sürümüdür.

| | |
|---|---|
| Uygulama | Flutter 3.50, Dart 3.14, Riverpod, go_router. Hedef platform Android 7 ve üstü |
| Backend | Supabase: PostgreSQL, kimlik doğrulama, canlı bildirim |
| Kapsam | 30 ekran, 20 tablo, 4 rol, 15 yetki |
| Testler | 1122 yerel, 241 gerçek veritabanına karşı, 3 uçtan uca akış. Kod kapsamı %98 |
| Yöntem | PDD (Prompt Driven Development) |

## Nasıl çalışıyor?

1. Hastane ihale açar: hangi ürün, kaç adet, hangi şartlarla, hangi tarihe kadar.
2. O alanda ürünü olan firmalara uygulama içinde anında bildirim gelir.
3. Firma önerilen teklif aralığını görür, şartları tek tek yanıtlar ve teklif verir.
4. Son tarih geçince hastane teklifleri karşılaştırır ve kazananı seçer. Her firma yalnızca kendi sonucunu öğrenir.

Yönetici hesapları onaylar, rollerin yetkilerini ve kategorileri yönetir. Denetçi kapanmış ihaleleri, raporları ve işlem kayıtlarını yalnızca görüntüler.

**Teklif nasıl gizli kalıyor?** Son tarih geçene kadar tutarı, teklifi veren firmadan başka kimse göremez. Yönetici ise hiçbir zaman göremez. Bu kural uygulamada değil veritabanının içindedir: biri uygulamayı atlayıp isteği elle gönderse de sonuç değişmez. Ayrıntısı [yetki dokümanında](docs/06-authentication-authorization.md), kanıtı [gizlilik testlerinde](test/backend/gizlilik_test.dart).

## Ekran görüntüleri

| Yönetici | Kurum | Firma | Denetçi |
|:-:|:-:|:-:|:-:|
| ![Yönetici ana sayfası](docs/ekran-goruntuleri/ana-sayfa-yonetici.png) | ![Kurum ana sayfası](docs/ekran-goruntuleri/ana-sayfa-kurum.png) | ![Firma ana sayfası](docs/ekran-goruntuleri/ana-sayfa-firma.png) | ![Denetçi ana sayfası](docs/ekran-goruntuleri/ana-sayfa-denetci.png) |

| İhale detayı | Teklif formu ve önerilen aralık | Gelen teklifler | Kazanan seçimi |
|:-:|:-:|:-:|:-:|
| ![İhale detayı](docs/ekran-goruntuleri/ihale-detayi.png) | ![Teklif formu](docs/ekran-goruntuleri/teklif-formu.png) | ![Gelen teklifler](docs/ekran-goruntuleri/gelen-teklifler.png) | ![Kazanan seçimi](docs/ekran-goruntuleri/kazanan-secimi.png) |

| Roller ve yetkiler | Raporlar | Bağlantı hatası | Boş liste |
|:-:|:-:|:-:|:-:|
| ![Roller ve yetkiler](docs/ekran-goruntuleri/roller-ve-yetkiler.png) | ![Raporlar](docs/ekran-goruntuleri/raporlar.png) | ![Bağlantı hatası](docs/ekran-goruntuleri/baglanti-hatasi.png) | ![Boş liste](docs/ekran-goruntuleri/bos-liste.png) |

## Telefona kurma

[Releases](https://github.com/smrahmet21/medihal-e-mobile/releases) sayfasındaki `medihal-e-1.0.0.apk` dosyasını telefona indirip aç. Android "bilinmeyen uygulama" izni ister. Yeni açılan kurum, firma ve denetçi hesapları yönetici onayından sonra kullanılabilir.

## Kaynak koddan çalıştırma

Flutter 3.50.4, Android SDK, açık bir emülatör veya telefon ve bir Supabase projesi gerekir.

1. Supabase'de yeni proje aç, Authentication ayarlarından "Confirm email" seçeneğini kapat.
2. `supabase/migrations/` içindeki dosyaları numara sırasıyla, **tek tek** SQL Editor'de çalıştır. Biri hata verirse sonrakine geçme: güvenlik kuralları atlanmış olabilir.
3. `env/uygulama.ornek.json` dosyasını `env/uygulama.json` adıyla kopyala, projenin adresini ve publishable anahtarını yaz.
4. Çalıştır:

```
flutter pub get
flutter run --dart-define-from-file=env/uygulama.json
```

İlk yönetici hesabı, örnek hesaplar ve ihaleler bir araçla oluşturulur, çünkü uygulamadan yönetici olarak kayıt olunamaz. `env/yonetim.ornek.json` dosyasını `env/yonetim.json` adıyla doldur ve çalıştır:

```
dart run tool/ornek_veri.dart env/yonetim.json
```

APK üretmek için:

```
flutter build apk --release --dart-define-from-file=env/uygulama.json --dart-define=SURUM=1.0.0
```

Testler `dart run tool/testler.dart` ile çalışır. Ayrı bir Supabase test projesi ister, ayrıntısı [test rehberinde](test/README.md).

## Dokümanlar

Proje, kod yazılmadan önce hazırlanan dokümanlara göre geliştirildi.

| Doküman | İçerik |
|---|---|
| [Proje tanımı](docs/01-project-overview.md) | Amaç, roller, kapsam |
| [Fonksiyonel gereksinimler](docs/02-functional-requirements.md) | 22 işlev, 26 iş kuralı |
| [Teknik mimari](docs/03-technical-architecture.md) | Teknolojiler, katmanlar, klasörler |
| [Veritabanı tasarımı](docs/04-database-design.md) | Tablolar, ilişkiler, fonksiyonlar |
| [Ekranlar ve arayüz](docs/05-ui-ux-guidelines.md) | Ekran listesi, gezinme, görsel kurallar |
| [Kimlik doğrulama ve yetki](docs/06-authentication-authorization.md) | Roller, yetki matrisi, satır güvenliği |
| [İzlenebilirlik](docs/07-traceability.md) | Gereksinim, prompt, kod ve test eşleşmesi |
| [Modüller](docs/modules) | 11 modülün ayrıntılı gereksinimleri |
| [Prompt'lar](docs/prompts/README.md) | Yapay zekâya verilen komutlar ve kullanım sırası |
| [Prompt günlüğü](docs/prompts/prompt-log.md) | Hangi aşamada ne istendi, ne çıktı, ne düzeltildi |
| [Test rehberi](test/README.md) | Testler nasıl çalışır, neyi doğrular |

## PDD nasıl uygulandı?

Her özellik aynı yoldan geçti: önce gereksinim, sonra prompt, sonra kod, sonra kabul ölçütleriyle kontrol ve günlük kaydı. Kod yorumlarında ve testlerde kuralın numarası yazar, böylece bir kural baştan sona izlenebilir. Teklifin gizliliği (G14) örneği:

| Aşama | Nerede? |
|---|---|
| Gereksinim | [docs/02](docs/02-functional-requirements.md) ve [modules/bid.md](docs/modules/bid.md) |
| Prompt | [prompts/bid.md](docs/prompts/bid.md) |
| Kod | [0003_guvenlik.sql](supabase/migrations/0003_guvenlik.sql) |
| Test | [gizlilik_test.dart](test/backend/gizlilik_test.dart) |
| Sonuç | [Günlük, 9 ve 29. satırlar](docs/prompts/prompt-log.md) |
