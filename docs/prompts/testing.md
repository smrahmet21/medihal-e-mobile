# Prompt: Test ve APK

| | |
|---|---|
| Faz | 9 |
| Ön koşul | Bütün ekranlar bitti, modül testleri geçiyor |
| Gereksinim | Bütün işlev ve kurallar, K1-K7 |
| Dokümanlar | [02](../02-functional-requirements.md), [07](../07-traceability.md) |
| Üretilen | Eksik testler, `integration_test/`, güncel `docs/07`, APK |

## Bağlam

1. **Amaç ve kapsam:** Kuralların hepsinin test edildiğini doğrulamak, eksikleri tamamlamak, uygulamayı baştan sona denemek ve APK üretmek. Yeni özellik eklenmez.
2. **Veri modelleri:** Var olanlar.
3. **Tablolar:** Test projesindeki 20 tablo. Uygulama projesine test verisi yazılmaz.
4. **Ekranlar:** 30 ekranın tamamı.
5. **İşlemler ve iş kuralları:** G1-G26.
6. **Backend iletişimi:** `test/backend/` ve `integration_test/` gerçek test projesine bağlanır.
7. **Yetki:** Dört rol ve oturumsuz kullanıcı.
8. **Hata ve doğrulama:** Kalan test, kuralı gevşeterek geçirilmez.
9. **Diğer modüller:** Hepsi.
10. **Test senaryoları:** Modül dokümanlarının son bölümleri ve aşağıdaki üç akış.
11. **Kod standartları:** [common-rules](common-rules.md) "Test" bölümü.

## Test türleri

Hepsini birlikte çalıştırmak ve kapsamı görmek için `dart run tool/testler.dart`. Yazım kuralları [test/README.md](../../test/README.md) dosyasındadır.

| Tür | Klasör | Neyi doğrular? | Komut |
|---|---|---|---|
| Birim | `test/birim/` | Para, tarih, form sınırları, yönlendirme | `flutter test test/birim` |
| Widget | `test/widget/` | Ekranların üç durumu, formlar, role göre düğmeler. Sahte repository | `flutter test test/widget` |
| Backend | `test/backend/` | Kurallar ve yetkiler, gerçek Supabase | `flutter test test/backend --dart-define-from-file=env/test.json --concurrency=1` |
| Uçtan uca | `integration_test/` | Emülatörde bütün akış | `flutter test integration_test --dart-define-from-file=env/test.json` |

## Adım 1: Eksik testleri bul

**Bitince:** Hangi kuralın gerçekten denendiği, hangisinin yalnızca denenmiş göründüğü bellidir.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `docs/prompts/prompt-log.md` | Genişler | Zayıf ve eksik satırların listesi |

Bu adımda kod ve test yazılmaz. Çıktı bir tablodur:

| Kural veya senaryo | Doğrulayan test | Durum |
|---|---|---|
| G14 rakip firma teklifi göremez | `gizlilik_test`: tablo, görünüm ve kimlikle sorar | Var |
| G6 metin olduğu gibi gösterilir | `ihale_test`: yalnızca başlık denenmiş | Zayıf |

### İş sırası

1. G1-G26 ve K1-K7 için satır aç.
2. Modül dokümanlarındaki her senaryoyu ekle.
3. Testin adını değil, içindeki `expect` satırlarını oku.
4. Durumu yaz, zayıfsa neyin denenmediğini de yaz.
5. Önem sırası: gizlilik, yetki, para, diğerleri.

### Verilecek prompt

```text
docs/07-traceability.md, docs/02 ve docs/modules/ içindeki "Test senaryoları" bölümlerini oku.
test/ klasöründeki bütün testleri incele. Bu adımda kod yazma.

Şu tabloyu çıkar: kural veya senaryo, onu gerçekten doğrulayan testin dosyası ve adı, durum.
- Testin adına değil içeriğine bak. Adında G14 yazıp yalnızca sayfanın açıldığını kontrol eden
  test, G14'ü doğrulamış sayılmaz.
- Durum: var, zayıf (nedeni), yok.
Sonra eksikleri önem sırasına diz: gizlilik, yetki, para, diğerleri.
```

### Kontrol

Tablodan rastgele 5 satır seçilir. Yazan test açılır ve kuralı gerçekten denediği görülür. Biri bile yanlışsa tablo baştan gözden geçirilir.

### Kabul ölçütleri

- [ ] G1-G26'nın hepsi tabloda.
- [ ] Rastgele seçilen 5 satır elle kontrol edildi ve doğru.

## Adım 2: Eksikleri tamamla

**Bitince:** Zayıf ve eksik satır kalmaz. Kaynak kodda olmaması gerekenler de testle aranır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `test/birim/kaynak_test.dart` | Yeni | `lib/` içinde gizli anahtar, `print`, ondalık para, örnek veri, katman atlayan çağrı arar. `docs/07` içindeki dosyaların varlığına bakar |
| `test/destek/dokuman.dart` | Genişler | Tablo ve fonksiyon listesini migration dosyalarından okur |
| `test/backend/gizlilik_test.dart` | Genişler | `teklif.incele` firmaya elle yazılsa da rakip teklifin görünmemesi |
| `test/backend/hesap_test.dart` | Genişler | Onaysız hesap bütün tablo, görünüm ve fonksiyonlarda |
| `test/backend/rol_test.dart` | Genişler | Bütün rol ve yetki eşleşmeleri |
| `test/backend/rapor_test.dart` | Genişler | Bütün işlemlerin kaydı |
| `test/backend/teklif_test.dart` | Genişler | En büyük fiyat ile en büyük miktarın çarpımı |
| `test/backend/bildirim_test.dart` | Genişler | İptal metninin teklif verene ve takip edene aynı gitmesi |
| `docs/07-traceability.md` | Genişler | Gerçek dosya adları |

### İş sırası

1. Önce gizlilik ve yetki eksikleri.
2. Testi yaz, kuralı boz, testin kaldığını gör, geri al.
3. Kaynak kodu okuyan testi yaz.
4. `docs/07` dosyasını gerçek adlarla eşitle.
5. Backend testlerinin arkasında satır bırakmadığını kontrol et.

### Verilecek prompt

```text
Önceki adımdaki tabloda "yok" ve "zayıf" olan satırlar için test yaz.

- Her yeni testi yazdıktan sonra kuralı test projesinde veya kodda geçici olarak boz ve testin kaldığını gör,
  sonra geri al. Bozunca geçen test bir şey doğrulamıyordur.
- Test bir hatayı ortaya çıkarırsa testi değiştirme, hatayı bildir.
- docs/07 dosyasındaki dosya adlarını gerçek adlarla eşitle.
```

### Kontrol

```
dart run tool/testler.dart
```

Biçim, kod denetimi, yerel testler, backend testleri ve kapsam tek komutta çalışır. Hepsi geçmelidir.

### Kabul ölçütleri

- [ ] Birim, widget ve backend testlerinin hepsi geçiyor.
- [ ] `docs/07` içindeki her dosya gerçekten var.

## Adım 3: Uçtan uca testler

**Bitince:** Uygulamanın kendisi, emülatörde ve gerçek veritabanıyla baştan sona üç kez denenmiştir.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `integration_test/ortak.dart` | Yeni | Giriş, çıkış, öğe bekleme, kendi verisini açma ve silme |
| `integration_test/teklif_akisi_test.dart` | Yeni | İhale, iki teklif, kapanış, kazanan, iki farklı sonuç |
| `integration_test/hesap_akisi_test.dart` | Yeni | Kayıt, bekleme, onay, ilk ihale |
| `integration_test/denetim_akisi_test.dart` | Yeni | Denetçinin görebildikleri, hiçbir yerde değiştirme düğmesi olmaması |
| `lib/screens/`, `lib/widgets/` | Genişler | Testin aradığı öğelere `Key`. Davranış değişmez |

### İş sırası

1. Ortak adımlar. Öğe görünene kadar beklenir, sabit süre yazılmaz.
2. Ekranlardaki öğelere `Key` ver.
3. En uzun akış: teklif.
4. Hesap, sonra denetim akışı.
5. Uygulamayı bilerek boz, akışın kaldığını gör, geri al.

### Verilecek prompt

```text
integration_test/ içinde üç akış yaz. Emülatörde gerçek test projesine bağlanır.

1. teklif_akisi_test.dart: kurum ihale açar; firma bildirimi görür, aralığı görür, teklif verir;
   ikinci firma ihaleyi açar, ilk teklife dair hiçbir şey göremez ve kendi teklifini verir;
   ihale service_role ile kapatılır; kurum teklifleri görür, kazananı seçer; iki firma kendi sonucunu görür.
2. hesap_akisi_test.dart: yeni kurum kayıt olur ve bekletilir; yönetici onaylar; kurum ihale açabilir.
3. denetim_akisi_test.dart: denetçi açık ihalede teklif göremez, kapanınca görür, hiçbir yerde
   değiştirme düğmesi görmez.

- Öğeleri metin yerine Key ile bul. Sabit süre bekleme, öğe görünene ve sayfa geçişi bitene kadar bekle.
- Yarıda kesilen çalıştırmadan açık oturum kalabilir, akışın başında kapat.
- Her akış kendi verisini oluşturur ve sonunda temizler.
- service_role istemcisi yalnızca integration_test/ içinde kurulur, lib/ içine girmez.
```

### Kontrol

```
flutter test integration_test --dart-define-from-file=env/test.json
flutter test integration_test --dart-define-from-file=env/test.json
```

Açık bir emülatör gerekir. İkinci çalıştırma, ilkinin veri bırakmadığını gösterir. Backend testleriyle aynı anda başlatılmaz.

### Kabul ölçütleri

- [ ] Üç akış art arda iki kez geçiyor.

## Adım 4: Ekran ve APK kontrolü

**Bitince:** Yayımlanabilir bir APK vardır. Dar ekranda, büyük yazıda ve internetsiz denenmiştir, içinde gizli anahtar yoktur.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `build/app/outputs/flutter-apk/app-release.apk` | Yeni | Release APK. Repoya girmez, sürüm sayfasına yüklenir |
| `lib/core/hatalar.dart` | Genişler | Gönderim sırasında kopan bağlantının mesajı |
| `test/birim/hatalar_test.dart` | Genişler | Kopan bağlantıyı üreten test |
| `docs/prompts/prompt-log.md` | Genişler | Bulunanlar ve aramaların sonucu |

Denenecek durumlar:

| Durum | Aranan sorun |
|---|---|
| 360 dp genişlik | Taşan yazı, ekran dışında kalan düğme |
| 800 dp genişlik | Uzayan form, tek sütun kalan liste |
| 1,3 yazı boyutu | Kesilen metin, üst üste binen öğe |
| Uçak modunda açılış | Sonsuz yükleniyor |
| Uçak modunda gönderim | İngilizce mesaj, kapalı kalan düğme, silinen form |

### İş sırası

1. 30 ekranı role göre gez, her durumu tabloya yaz.
2. Bulunan hatanın önce testini yaz, kaldığını gör, sonra düzelt.
3. `lib/` aramalarını yap.
4. APK üret, emülatöre veya telefona kur, giriş yap ve teklif ver.
5. APK'yı aç ve gizli değerleri ara. Aramanın çalıştığını, içinde olması gereken publishable anahtarı bularak göster.

### Verilecek prompt

```text
1. 30 ekranı şu durumlarda aç: 360 dp genişlik, 800 dp genişlik, 1,3 yazı boyutu, uçak modu.
   Uçak modunu iki yerde dene: ekran açılırken ve açık form gönderilirken.
   Taşma, sonsuz yükleniyor, İngilizce hata mesajı ve kapalı kalan düğme ara. Bulduklarını listele, düzelt.
2. lib/ içinde şunları ara ve sonucu yaz: secret, service_role, print(, double (para ile ilgili),
   package:flutter/material.dart, sahte veri.
3. APK üret: flutter build apk --release --dart-define-from-file=env/uygulama.json
4. APK içinde secret anahtar olmadığını doğrula.
```

### Kontrol

```
dart run tool/testler.dart
flutter build apk --release --dart-define-from-file=env/uygulama.json --dart-define=SURUM=1.0.0
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Publishable anahtar bulunamıyorsa arama geçersizdir, dosyalar açılmamıştır. Secret anahtar ve örnek şifre hiçbir dosyada çıkmamalıdır.

### Kabul ölçütleri

- [ ] APK gerçek telefona kuruldu, giriş yapıldı ve teklif verildi.
- [ ] Release sürümünde ağ bağlantısı çalışıyor.
- [ ] Aramalarda sorunlu sonuç yok.
