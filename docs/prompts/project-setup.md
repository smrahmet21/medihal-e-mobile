# Prompt: Proje Kurulumu

| | |
|---|---|
| Faz | 1 |
| Ön koşul | Flutter 3.50.4, Android SDK ve emülatör kurulu, `flutter doctor` Android için hatasız. Proje, yolunda Türkçe karakter olmayan bir klasörde |
| Dokümanlar | [03](../03-technical-architecture.md), [05](../05-ui-ux-guidelines.md) |
| Üretilen | `pubspec.yaml`, `analysis_options.yaml`, `lib/main.dart`, `lib/uygulama.dart`, `lib/core/ortam.dart`, `env/`, `assets/gorsel/` |

Bu adımda ekran, model ve veritabanı yazılmaz.

## Adım 1: Proje ve paketler

**Bitince:** Boş ama derlenen bir Flutter projesi vardır. Paketler tamamdır, şablonun örnek kodu silinmiştir.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `pubspec.yaml` | Yeni | Uygulama paketleri: `material_ui`, `flutter_riverpod`, `go_router`, `supabase_flutter`, `intl`, `flutter_localizations`. Geliştirme: `flutter_lints`, `flutter_test`, `integration_test`, `supabase` |
| `pubspec.lock` | Yeni | Paketlerin kesin sürümleri. Repoya girer, herkes aynı sürümü kurar |
| `analysis_options.yaml` | Yeni | `flutter_lints` ve ek kurallar: katı tür denetimi, `avoid_print`, `prefer_const_constructors`, `unawaited_futures` |
| `android/` | Yeni | Şablonun Android projesi. Değişen tek dosya `android/app/src/main/AndroidManifest.xml`: INTERNET izni ve "MEDİHAL-E" adı |
| `.metadata` | Yeni | Flutter'ın kendi kaydı, elle değiştirilmez |
| `lib/` | Aynı kalır | Yedi klasör duruyor, kod henüz yok |

### İş sırası

1. `flutter --version` ile sürümü doğrula. 3.50.4 değilse dur ve söyle.
2. Projeyi kur, ardından `git status` ile var olan dosyaların değişmediğini gör.
3. Paketleri ekle, şablonun fazladan eklediğini çıkar.
4. Kod denetimi kurallarını yaz.
5. Manifest dosyasını düzenle.
6. Şablonun örnek kodunu sil ve denetimi çalıştır.

### Verilecek prompt

```text
docs/03-technical-architecture.md dosyasını oku. Bu klasörde bir Flutter projesi kur.

YAPILACAKLAR
1. Çalıştır: flutter create . --project-name medihale_mobil --org com.medihale --platforms android
   Var olan docs/, plan/, lib/ klasörlerine, README.md ve .gitignore dosyalarına dokunma.
2. Şu paketleri ekle: material_ui, flutter_riverpod, go_router, supabase_flutter, intl ve
   SDK'dan flutter_localizations. Geliştirme bağımlılığı: flutter_lints, supabase ve SDK'dan
   integration_test. Sürümler docs/03'teki tabloya uygun olsun.
   Şablonun kendiliğinden eklediği cupertino_icons paketini çıkar.
3. analysis_options.yaml: flutter_lints üstüne strict-casts, strict-inference,
   avoid_print, prefer_const_constructors, unawaited_futures ekle.
4. android/app/src/main/AndroidManifest.xml dosyasına INTERNET izni ekle. Şablonda yalnızca
   debug sürümünde vardır, eklenmezse APK backend'e bağlanamaz.
5. Uygulamanın telefonda görünen adını "MEDİHAL-E" yap.
6. Şablonun sayaç örneğini ve test/widget_test.dart dosyasını sil.

SINIRLAR
- Listede olmayan paket ekleme.
- android/ içindeki Gradle, AGP ve Kotlin sürümlerini değiştirme, şablonunki Flutter 3.50 ile uyumludur.

BİTİNCE
flutter analyze çıktısını ve pubspec.yaml bağımlılıklarını göster.
```

### Kontrol

```
flutter pub get
flutter analyze
git status --short
```

`git status` çıktısında `docs/`, `plan/` ve `.gitignore` görünmemelidir.

### Kabul ölçütleri

- [ ] `flutter analyze` hatasız.
- [ ] `docs/`, `plan/` ve `.gitignore` değişmemiş.
- [ ] `lib/` içinde yedi klasör duruyor: core, models, services, repositories, providers, screens, widgets.

## Adım 2: Ortam ayarları ve başlangıç

**Bitince:** Uygulama emülatörde açılır ve adını gösterir. Bağlantı ayarı eksikse hangisinin eksik olduğunu söyleyip durur.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/core/ortam.dart` | Yeni | `Ortam.supabaseUrl`, `Ortam.supabasePublishableKey`, `Ortam.kontrolEt()` |
| `lib/main.dart` | Yeni | Başlangıç sırası: bağlayıcı, ayar kontrolü, Türkçe tarih verisi, Supabase, `ProviderScope` |
| `lib/uygulama.dart` | Yeni | `Uygulama`: başlık, Türkçe dil, geçici açılış sayfası |
| `env/uygulama.ornek.json` | Yeni | Uygulamanın okuduğu iki ayar, boş |
| `env/yonetim.ornek.json` | Yeni | Örnek veri aracının okuduğu ayarlar, boş |
| `env/test.ornek.json` | Yeni | Backend testlerinin okuduğu ayarlar, boş |
| `.vscode/launch.json` | Yeni | F5 ile doğru ayar dosyasıyla başlatma |
| `test/birim/ortam_test.dart` | Yeni | Eksik ayarın adı hata metninde geçer |
| `test/widget/uygulama_test.dart` | Yeni | Uygulama Türkçe açılır |

### İş sırası

1. `ortam.dart` ve testi. Hata metni kullanıcıya ne yapacağını da söyler.
2. Üç örnek `env` dosyası. Gerçek dosyaları geliştirici kendisi doldurur.
3. `main.dart`, sonra `uygulama.dart`. Ayar kontrolü Supabase'den önce çalışır, yoksa anlaşılmaz bir ağ hatası gelir.
4. `launch.json` ve widget testi.

### Verilecek prompt

```text
docs/03-technical-architecture.md "Ortam ayarları" bölümünü oku.

YAPILACAKLAR
1. lib/core/ortam.dart: SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY değerlerini
   String.fromEnvironment ile oku. Biri boşsa hangisinin eksik olduğunu ve
   --dart-define-from-file=env/uygulama.json ile çalıştırılması gerektiğini söyleyen hata ver.
2. env/uygulama.ornek.json, env/yonetim.ornek.json ve env/test.ornek.json dosyalarını
   boş değerlerle oluştur:
   - uygulama: SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY
   - yonetim: SUPABASE_URL, SUPABASE_SECRET_KEY, ORNEK_SIFRE
   - test: SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, SUPABASE_SECRET_KEY, ORNEK_SIFRE
   .gitignore bu üç dosyanın gerçek hallerini dışarıda bırakıyor mu, kontrol et.
3. lib/main.dart: bağlayıcıyı başlat, intl için tr_TR tarih verisini yükle, Supabase'i
   publishableKey ile başlat, uygulamayı ProviderScope içinde çalıştır.
   ProviderScope'ta retry: (sayi, hata) => null olsun.
4. lib/uygulama.dart: MaterialApp, dil yalnızca Türkçe, başlık MEDİHAL-E,
   şimdilik ortasında uygulama adı yazan boş bir sayfa.
5. .vscode/launch.json: uygulamayı env/uygulama.json ile başlatan ayar.
6. Testler: test/birim/ortam_test.dart eksik ayar hatasını, test/widget/uygulama_test.dart
   uygulamanın Türkçe açıldığını ve adını gösterdiğini sınar.

SINIRLAR
- Gerçek anahtar yazma, sorma ve ekrana basma.
- Yerelleştirme için material_ui'den gelen GlobalMaterialLocalizations.delegates yeter.
  flutter_localizations'ı ayrıca içe aktarma, aynı sınıfları dışa aktardığı için ad çakışır.
```

### Kontrol

```
flutter test test/birim/ortam_test.dart test/widget/uygulama_test.dart
flutter run --dart-define-from-file=env/uygulama.json
flutter run
git status --short env
```

Üçüncü komut bilerek ayarsızdır: uygulama "Eksik ayar: SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY" hatasını vermelidir.

### Kabul ölçütleri

- [ ] Uygulama emülatörde açılıyor ve uygulama adı görünüyor.
- [ ] `env/uygulama.json` verilmeden çalıştırılınca anlaşılır hata veriyor.
- [ ] `git status` gerçek anahtar dosyalarını göstermiyor.

## Adım 3: Görseller

**Bitince:** Ürün fotoğrafları uygulamanın içindedir ve kaynakları yazılıdır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `assets/gorsel/` | Yeni | 20 fotoğraf: 18 ürün türü için birer tane, ayrıca `kapak.jpg` ve `form.jpg` |
| `assets/gorsel/KAYNAKLAR.md` | Yeni | Her fotoğrafın adresi, sahibi ve lisansı |
| `pubspec.yaml` | Genişler | `assets/gorsel/` klasörü |

### İş sırası

1. Fotoğrafları kopyala, kaynaktakiyle aynı olduklarını dosya özetiyle karşılaştır.
2. Kaynak listesindeki klasör yolunu düzelt.
3. Klasörü `pubspec.yaml` dosyasına ekle.

Dosya adları önemlidir: `0006_sabit_veri.sql` içindeki ürün türleri fotoğrafa adıyla başvurur.

### Verilecek prompt

```text
Web projesinin src/main/resources/gorsel klasöründeki 20 fotoğrafı assets/gorsel/ klasörüne kopyala.
belgeler/gorsel-kaynaklari.md dosyasını assets/gorsel/KAYNAKLAR.md olarak al ve içindeki
klasör yolunu yeni yere göre düzelt. pubspec.yaml içine assets/gorsel/ ekle.
Fotoğrafları yeniden boyutlandırma, adlarını değiştirme.
```

### Kontrol

```
ls assets/gorsel/*.jpg | wc -l
flutter build apk --debug --dart-define-from-file=env/uygulama.json
```

İlk komut 20 yazmalıdır.

### Kabul ölçütleri

- [ ] 20 fotoğraf ve kaynak listesi yerinde.
- [ ] Uygulama hâlâ derleniyor.
