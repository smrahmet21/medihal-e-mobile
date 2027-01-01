# Testler

Her iş kuralının çalıştığını gösteren testler. Kural numaraları (`G13`, `K4`) [docs/02](../docs/02-functional-requirements.md) dosyasından gelir, hangi kuralı hangi testin doğruladığı [docs/07](../docs/07-traceability.md) dosyasındadır.

## Çalıştırma

```
dart run tool/testler.dart            biçim, kod denetimi, bütün testler ve kapsam
dart run tool/testler.dart --yerel    aynısı, internet gerektiren backend testleri olmadan
```

Backend testleri `env/test.json` dosyasını ister, örneği `env/test.ornek.json` dosyasındadır. Yalnızca test projesine bağlanır, uygulamanın verisine dokunmaz.

Tek bir bölüm için:

```
flutter test test/birim
flutter test test/widget
flutter test test/backend --dart-define-from-file=env/test.json --concurrency=1
flutter test integration_test --dart-define-from-file=env/test.json
```

Son satır açık bir emülatör ister ve `testler.dart` içinde çalışmaz. Backend testleriyle aynı anda başlatılmaz, ikisi de aynı test projesini kullanır.

## Katmanlar

| Klasör | Neyi doğrular? | Neye bağlanır? |
|---|---|---|
| `birim/` | Para, tarih, form sınırları, hata çevirisi, adres ve yetki eşleşmesi, oturum durumları | Hiçbir şeye |
| `widget/` | Ekranların davranışı ve uygulamanın bütün olarak akışı | Sahte servis ve repository |
| `backend/` | Kuralları ve yetkileri veritabanının uyguladığını, uygulamanın sunucuyla doğru konuştuğunu | Gerçek Supabase test projesi |
| `../integration_test/` | Uygulamanın kendisiyle üç akış: teklif, hesap ve denetim | Emülatör ve gerçek Supabase test projesi |
| `destek/` | Test değildir. Ortak adımlar, sahteler ve doküman okuyucu | |

`birim/kaynak_test.dart` kodu çalıştırmaz, okur: gizli anahtar, `print`, kuruş yerine ondalık para, örnek veri ve katman atlayan çağrı arar. `docs/07` içindeki dosyaların var olduğuna da bakar.

Güvenlik kuralları sahte istemciyle denenmez. Sahteyle geçen test, veritabanının rakip firmaya teklifi göstermediğini kanıtlamaz.

## Yazım kuralları

- **Ad, beklenen davranışı söyler.** Bir kuralı doğruluyorsa numarasıyla başlar: `G14 rakip firma teklifi hiçbir durumda göremez`.
- **Sınırlar üç noktadan denenir:** altı, kendisi ve üstü. Örneğin başlık için 2, 3, 150 ve 151 karakter.
- **Beklenen değer mümkünse dokümandan okunur.** Ekran adresleri, rollerin yetkileri ve renkler `destek/dokuman.dart` ile `docs/` tablolarından gelir. Doküman ile kod ayrılırsa test kalır.
- **Her ekran `ekranKurallari` ile denenir:** 360 dp genişlikte 1,3 yazı boyutu, 800 dp genişlik, son satırın gezinme çubuğunun üstünde kalması, en az 48 dp dokunma alanı, ekran okuyucu için düğme adı ve yazının zeminden ayırt edilmesi.
- **Her test kendi verisini kurar ve siler.** Testler sıraya ve birbirine bağlı değildir.
- **Uçtan uca testte öğe `Key` ile bulunur ve sabit süre beklenmez.** Öğe gelene ve sayfa geçişi bitene kadar ekran çizilir, 30 saniyede gelmezse test ekrandaki yazıları göstererek kalır.
- **Şifre ve anahtar yazılmaz,** `env/` dosyasından okunur.

## Testin kendisi nasıl kontrol edilir?

Geçen test, bozuk kodda da geçiyorsa bir şey doğrulamıyordur. Bu yüzden önemli testlerde kod veya kural bilerek bozulur, testin kaldığı görülür ve değişiklik geri alınır. Örneğin teklif tablosunun satır kuralı gevşetilince 17 gizlilik testinden 9'u kalır.
