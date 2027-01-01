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

```text
docs/07-traceability.md, docs/02 ve docs/modules/ içindeki "Test senaryoları" bölümlerini oku.
test/ klasöründeki bütün testleri incele. Bu adımda kod yazma.

Şu tabloyu çıkar: kural veya senaryo, onu gerçekten doğrulayan testin dosyası ve adı, durum.
- Testin adına değil içeriğine bak. Adında G14 yazıp yalnızca sayfanın açıldığını kontrol eden
  test, G14'ü doğrulamış sayılmaz.
- Durum: var, zayıf (nedeni), yok.
Sonra eksikleri önem sırasına diz: gizlilik, yetki, para, diğerleri.
```

Kabul ölçütleri:

- [ ] G1-G26'nın hepsi tabloda.
- [ ] Rastgele seçilen 5 satır elle kontrol edildi ve doğru.

## Adım 2: Eksikleri tamamla

```text
Önceki adımdaki tabloda "yok" ve "zayıf" olan satırlar için test yaz.

- Her yeni testi yazdıktan sonra kuralı test projesinde veya kodda geçici olarak boz ve testin kaldığını gör,
  sonra geri al. Bozunca geçen test bir şey doğrulamıyordur.
- Test bir hatayı ortaya çıkarırsa testi değiştirme, hatayı bildir.
- docs/07 dosyasındaki dosya adlarını gerçek adlarla eşitle.
```

Kabul ölçütleri:

- [ ] Birim, widget ve backend testlerinin hepsi geçiyor.
- [ ] `docs/07` içindeki her dosya gerçekten var.

## Adım 3: Uçtan uca testler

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

Kabul ölçütleri:

- [ ] Üç akış art arda iki kez geçiyor.

## Adım 4: Ekran ve APK kontrolü

```text
1. 30 ekranı şu durumlarda aç: 360 dp genişlik, 800 dp genişlik, 1,3 yazı boyutu, uçak modu.
   Uçak modunu iki yerde dene: ekran açılırken ve açık form gönderilirken.
   Taşma, sonsuz yükleniyor, İngilizce hata mesajı ve kapalı kalan düğme ara. Bulduklarını listele, düzelt.
2. lib/ içinde şunları ara ve sonucu yaz: secret, service_role, print(, double (para ile ilgili),
   package:flutter/material.dart, sahte veri.
3. APK üret: flutter build apk --release --dart-define-from-file=env/uygulama.json
4. APK içinde secret anahtar olmadığını doğrula.
```

Kabul ölçütleri:

- [ ] APK gerçek telefona kuruldu, giriş yapıldı ve teklif verildi.
- [ ] Release sürümünde ağ bağlantısı çalışıyor.
- [ ] Aramalarda sorunlu sonuç yok.
