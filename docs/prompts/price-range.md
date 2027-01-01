# Prompt: Teklif Aralığı

| | |
|---|---|
| Faz | 6 |
| Ön koşul | [bid](bid.md) Adım 1 |
| Gereksinim | F15 / G17 |
| Modül | [price-range](../modules/price-range.md) |
| Üretilen | `models/teklif_araligi.dart`, `widgets/aralik_karti.dart`, `teklif_repository.dart` içinde bir metot, `test/backend/aralik_test.dart` |

## Bağlam

1. **Amaç ve kapsam:** Firmaya geçmiş ihalelerden hesaplanan fiyat önerisi. Yapay zekâ veya tahmin yoktur.
2. **Veri modelleri:** `TeklifAraligi` (altKurus, ortaKurus, ustKurus, teklifSayisi).
3. **Tablolar:** `ihale` ve `teklif` okunur, yeni tablo yoktur.
4. **Ekranlar:** E21 içindeki `AralikKarti`.
5. **İşlemler ve iş kuralları:** G17: son 12 ay, kapanmış, iptal edilmemiş, aynı ürün türü, en az 5 teklif ve 3 firma.
6. **Backend iletişimi:** `rpc('teklif_araligi')`. Hesap veritabanındadır, çünkü firma başkalarının tekliflerini okuyamaz.
7. **Yetki:** `teklif.ver` ve kategoride ürünü olmak.
8. **Hata ve doğrulama:** Kart hata verse de teklif formu çalışır. Aralık dışı fiyat uyarır, engellemez.
9. **Diğer modüller:** Yalnızca teklif formu kullanır.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Kart ve uyarı

```text
docs/modules/price-range.md dosyasını oku.

- teklif_repository.dart içine aralik(ihaleId) ekle. Boş yanıt null olur, hata değildir.
- AralikKarti: üç değer, toplam büyük, birim fiyat küçük. 360 dp'de üç sütun sığmıyorsa alt alta dizilir.
- Alttaki açıklama metninde ürün adı ve teklif sayısı yazar. Firma ve ihale adı yazmaz.
- Formda fiyat aralığın altında veya üstündeyse alanın altında uyarı çıkar, gönderme engellenmez.
- Hesabı Dart'ta yeniden yapma, yalnızca miktarla çarp.

TEST: test/widget/teklif_test.dart içine: aralık var, yok, hatalı; uyarı metinleri; uyarıyla gönderme.
```

Kabul ölçütleri:

- [ ] Örnek veride 5.000 çift cerrahi eldiven için 225.000, 240.000 ve 275.000 TL görünüyor.

## Adım 2: Hesabın testi

```text
docs/modules/price-range.md "Test senaryoları" bölümünü oku, test/backend/aralik_test.dart dosyasını yaz.

- Her test kendi ürün türünü service_role ile oluşturur, böylece örnek veri sonucu etkilemez.
- 7 fiyatlık örnek, uç fiyat, 4 teklif, 2 firmadan 5 teklif, açık ihale, iptal, 12 ay sınırı
  (tam 12 ay önce kapanan dahil, bir gün eskisi değil), başka ürün ve yetkisiz firma.

SINIR: Beklenen değerleri fonksiyonun çıktısından alma, dokümandaki örnekten elle hesapla.
```

Kabul ölçütleri:

- [ ] Testler geçiyor ve web sürümündeki örnekle aynı sonucu veriyor.
