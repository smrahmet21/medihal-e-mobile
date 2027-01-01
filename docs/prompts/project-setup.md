# Prompt: Proje Kurulumu

| | |
|---|---|
| Faz | 1 |
| Ön koşul | Flutter 3.50.4, Android SDK ve emülatör kurulu, `flutter doctor` Android için hatasız. Proje, yolunda Türkçe karakter olmayan bir klasörde |
| Dokümanlar | [03](../03-technical-architecture.md), [05](../05-ui-ux-guidelines.md) |
| Üretilen | `pubspec.yaml`, `analysis_options.yaml`, `lib/main.dart`, `lib/uygulama.dart`, `lib/core/ortam.dart`, `env/`, `assets/gorsel/` |

Bu adımda ekran, model ve veritabanı yazılmaz.

## Adım 1: Proje ve paketler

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

Kabul ölçütleri:

- [ ] `flutter analyze` hatasız.
- [ ] `docs/`, `plan/` ve `.gitignore` değişmemiş.
- [ ] `lib/` içinde yedi klasör duruyor: core, models, services, repositories, providers, screens, widgets.

## Adım 2: Ortam ayarları ve başlangıç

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

Kabul ölçütleri:

- [ ] Uygulama emülatörde açılıyor ve uygulama adı görünüyor.
- [ ] `env/uygulama.json` verilmeden çalıştırılınca anlaşılır hata veriyor.
- [ ] `git status` gerçek anahtar dosyalarını göstermiyor.

## Adım 3: Görseller

```text
Web projesinin src/main/resources/gorsel klasöründeki 20 fotoğrafı assets/gorsel/ klasörüne kopyala.
belgeler/gorsel-kaynaklari.md dosyasını assets/gorsel/KAYNAKLAR.md olarak al ve içindeki
klasör yolunu yeni yere göre düzelt. pubspec.yaml içine assets/gorsel/ ekle.
Fotoğrafları yeniden boyutlandırma, adlarını değiştirme.
```

Kabul ölçütleri:

- [ ] 20 fotoğraf ve kaynak listesi yerinde.
- [ ] Uygulama hâlâ derleniyor.
