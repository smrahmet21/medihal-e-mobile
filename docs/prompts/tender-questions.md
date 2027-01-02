# Prompt: İhale Soruları

| | |
|---|---|
| Faz | 8, zaman azalırsa atlanabilir |
| Ön koşul | [tender](tender.md), [notification](notification.md) |
| Gereksinim | F13 / G24 |
| Modül | [tender-questions](../modules/tender-questions.md) |
| Üretilen | `models/ihale_sorusu.dart`, `repositories/soru_repository.dart`, `providers/soru_provider.dart`, `screens/ihale/sorular_screen.dart`, `test/backend/soru_test.dart` |

## Bağlam

1. **Amaç ve kapsam:** Firma soru sorar, kurum yanıtlar, herkes okur. Soranın adı gizlidir.
2. **Veri modelleri:** `IhaleSorusu` (id, soru, yanit, soruldu, yanitlandi, benim). Firma alanı yoktur ve eklenmez.
3. **Tablolar:** `ihale_sorusu`. Doğrudan erişim izni yoktur.
4. **Ekranlar:** E07.
5. **İşlemler ve iş kuralları:** G24. Yanıt bir kez verilir, ihale kapanana kadar.
6. **Backend iletişimi:** `rpc('ihale_sorulari')`, `rpc('soru_sor')`, `rpc('soru_yanitla')`.
7. **Yetki:** `ihale.oku`, `soru.sor`, `soru.yanitla` ve ihalenin sahibi olmak.
8. **Hata ve doğrulama:** Soru 10-500, yanıt 1-1000 karakter.
9. **Diğer modüller:** E06 soru sayısını gösterir. Bildirimler veritabanında oluşur.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Sorular ekranı

**Bitince:** Firma adı görünmeden soru sorar, kurum bir kez yanıtlar, herkes okur.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/ihale_sorusu.dart` | Yeni | `IhaleSorusu`. Firma alanı yoktur |
| `lib/repositories/soru_repository.dart` | Yeni | `sorular`, `sor`, `yanitla` |
| `lib/providers/soru_provider.dart` | Yeni | `sorularProvider`, `soruIzniProvider`: kim, ne zaman sorabilir ve yanıtlayabilir |
| `lib/screens/ihale/sorular_screen.dart` | Yeni | E07 ve alttan açılan soru ve yanıt formları |
| `lib/core/router.dart` | Genişler | E07 |
| `test/birim/modeller_test.dart` | Genişler | `IhaleSorusu.fromJson` |
| `test/widget/soru_test.dart` | Yeni | Düğmelerin kimde göründüğü, soru sorma, yanıtlama |
| `test/backend/soru_test.dart` | Yeni | G24 ve sınırlar |
| `test/backend/gizlilik_test.dart` | Aynı kalır | Soranın hiçbir yerde görünmemesi Faz 2'de yazıldı, burada yeniden çalıştırılır |

Kim ne yapabilir?

| Hesap | İhale açıkken | Kapalı, yakında veya iptal |
|---|---|---|
| Firma | Okur, sorar | Okur |
| İhalenin kurumu | Okur, yanıtlar | Okur |
| Başka kurum, denetçi, yönetici | Okur | Okur |

### İş sırası

1. Model. Alan adları `ihale_sorulari` yanıtıyla birebir aynıdır.
2. Repository ve sağlayıcı. İzin kararı ekranda değil, ayrı sağlayıcıda verilir.
3. Ekran ve iki kısa form.
4. Gönderince liste, ihale detayındaki soru sayısı ve ana sayfa yenilenir.
5. Backend testleri. Yanıttaki alanların tam listesi denenir, fazladan alan testi bozar.

### Verilecek prompt

```text
docs/modules/tender-questions.md dosyasını oku. E07 ekranını yaz, E06'daki satırı ona bağla.

- Soru yazma alanı yalnızca soru.sor yetkisi olan firmaya ve ihale açıkken görünür.
- Yanıtla, yalnızca ihalenin kurumuna ve yanıtsız soruda görünür.
- Gönderince liste sunucudan yenilenir.
- Kuruma "bu soruyu hangi firma sordu" sorusunun yanıtı hiçbir yerde verilmez.

TEST: test/backend/soru_test.dart: modül dokümanındaki bütün senaryolar. ihale_sorulari yanıtındaki alan
adlarının tam olarak id, soru, yanit, soruldu, yanitlandi, benim olduğunu doğrula, fazladan alan testi bozsun.
```

### Kontrol

```
flutter test test/birim/modeller_test.dart test/widget/soru_test.dart
flutter test test/backend/soru_test.dart test/backend/gizlilik_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Emülatörde `firma1` soru sorar, `kurum1` yanıtlar, `firma2` aynı ekranı açar. `firma2` soruyu ve yanıtı görür, kimin sorduğunu görmez.

### Kabul ölçütleri

- [ ] Kurum hesabıyla gelen yanıtta firmayı belli eden hiçbir alan yok.
- [ ] Soru sorunca kurumun, yanıtlanınca firmanın zili artıyor.
