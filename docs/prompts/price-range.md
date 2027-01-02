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

**Bitince:** Firma fiyat yazmadan önce geçmiş ihalelere göre bir aralık görür. Aralığın dışında fiyat yazabilir, yalnızca uyarılır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/teklif_araligi.dart` | Yeni | `TeklifAraligi`: alt, orta, üst kuruş ve teklif sayısı |
| `lib/repositories/teklif_repository.dart` | Genişler | `aralik(ihaleId)`, veri azsa `null` |
| `lib/providers/teklif_provider.dart` | Genişler | `teklifAraligiProvider` |
| `lib/widgets/aralik_karti.dart` | Yeni | Üç tutar, açıklama, kendi hata durumu |
| `lib/screens/teklif/teklif_formu_screen.dart` | Genişler | Kart ve fiyat alanının altındaki uyarı |
| `test/birim/teklif_test.dart` | Genişler | Aralık modeli |
| `test/widget/teklif_test.dart` | Genişler | Aralık var, yok, hatalı; uyarıyla gönderme |

### İş sırası

1. Model ve repository metodu.
2. Kart. Üç durumu da kendi içinde gösterir, hatası formu durdurmaz.
3. Karta yer bırakılan yere yerleştir.
4. Fiyat değişince uyarıyı hesapla: aralığın altında, içinde, üstünde.

### Verilecek prompt

```text
docs/modules/price-range.md dosyasını oku.

- teklif_repository.dart içine aralik(ihaleId) ekle. Boş yanıt null olur, hata değildir.
- AralikKarti: üç değer, toplam büyük, birim fiyat küçük. 360 dp'de üç sütun sığmıyorsa alt alta dizilir.
- Alttaki açıklama metninde ürün adı ve teklif sayısı yazar. Firma ve ihale adı yazmaz.
- Formda fiyat aralığın altında veya üstündeyse alanın altında uyarı çıkar, gönderme engellenmez.
- Hesabı Dart'ta yeniden yapma, yalnızca miktarla çarp.

TEST: test/widget/teklif_test.dart içine: aralık var, yok, hatalı; uyarı metinleri; uyarıyla gönderme.
```

### Kontrol

```
flutter test test/birim/teklif_test.dart test/widget/teklif_test.dart
```

Örnek veride `firma1` ile cerrahi eldiven ihalesinin formu açılır:

| Değer | Birim fiyat | 5.000 çift için toplam |
|---|---|---|
| Alt | 45 TL | 225.000,00 TL |
| Orta | 48 TL | 240.000,00 TL |
| Üst | 55 TL | 275.000,00 TL |

`40` yazınca alanın altında "Fiyatınız önerilen aralığın altında." çıkar, teklif yine gönderilir.

### Kabul ölçütleri

- [ ] Örnek veride 5.000 çift cerrahi eldiven için 225.000, 240.000 ve 275.000 TL görünüyor.

## Adım 2: Hesabın testi

**Bitince:** Hesabın doğru olduğu, elle hesaplanmış örneklerle gösterilmiştir.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `test/backend/aralik_test.dart` | Yeni | G17'nin bütün koşulları ve kimin göremeyeceği |

Elle hesap örneği: 7 fiyat küçükten büyüğe 40, 42, 45, 48, 50, 55, 60.

| Değer | Sıra hesabı | Fiyat |
|---|---|---|
| Alt | 7 × 0,25 = 1,75, yukarı yuvarlanır: 2. sıra | 42 |
| Orta | 7 × 0,50 = 3,5, yukarı yuvarlanır: 4. sıra | 48 |
| Üst | 7 × 0,75 = 5,25, yukarı yuvarlanır: 6. sıra | 55 |

### İş sırası

1. Her test için ayrı ürün türü açan yardımcı.
2. 7 fiyatlık örnek ve uç fiyat.
3. Yetersiz veri: 4 teklif, 2 firma.
4. Hesaba girmemesi gerekenler: açık, iptal, eski, başka ürün.
5. Göremeyenler: kategoride ürünü olmayan firma, kurum, denetçi, yönetici, onaysız hesap.

### Verilecek prompt

```text
docs/modules/price-range.md "Test senaryoları" bölümünü oku, test/backend/aralik_test.dart dosyasını yaz.

- Her test kendi ürün türünü service_role ile oluşturur, böylece örnek veri sonucu etkilemez.
- 7 fiyatlık örnek, uç fiyat, 4 teklif, 2 firmadan 5 teklif, açık ihale, iptal, 12 ay sınırı
  (tam 12 ay önce kapanan dahil, bir gün eskisi değil), başka ürün ve yetkisiz firma.

SINIR: Beklenen değerleri fonksiyonun çıktısından alma, dokümandaki örnekten elle hesapla.
```

### Kontrol

```
flutter test test/backend/aralik_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

60 yerine 6000 yazılan denemede üst değer 55 olarak kalmalıdır. Değişiyorsa hesap en yüksek fiyatı alıyordur.

### Kabul ölçütleri

- [ ] Testler geçiyor ve web sürümündeki örnekle aynı sonucu veriyor.
