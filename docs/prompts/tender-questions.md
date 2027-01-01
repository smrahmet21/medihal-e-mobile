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

```text
docs/modules/tender-questions.md dosyasını oku. E07 ekranını yaz, E06'daki satırı ona bağla.

- Soru yazma alanı yalnızca soru.sor yetkisi olan firmaya ve ihale açıkken görünür.
- Yanıtla, yalnızca ihalenin kurumuna ve yanıtsız soruda görünür.
- Gönderince liste sunucudan yenilenir.
- Kuruma "bu soruyu hangi firma sordu" sorusunun yanıtı hiçbir yerde verilmez.

TEST: test/backend/soru_test.dart: modül dokümanındaki bütün senaryolar. ihale_sorulari yanıtındaki alan
adlarının tam olarak id, soru, yanit, soruldu, yanitlandi, benim olduğunu doğrula, fazladan alan testi bozsun.
```

Kabul ölçütleri:

- [ ] Kurum hesabıyla gelen yanıtta firmayı belli eden hiçbir alan yok.
- [ ] Soru sorunca kurumun, yanıtlanınca firmanın zili artıyor.
