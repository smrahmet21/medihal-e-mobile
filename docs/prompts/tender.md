# Prompt: İhale

| | |
|---|---|
| Faz | 5 |
| Ön koşul | [product-catalog](product-catalog.md) Adım 1-2 |
| Gereksinim | F09, F10, F11, F12 / G1-G9, G18, G19 |
| Modül | [tender](../modules/tender.md) |
| Üretilen | `models/ihale.dart`, `models/ihale_detayi.dart`, `models/teklif_sonucu.dart`, `repositories/ihale_repository.dart`, `providers/ihale_provider.dart`, `widgets/ihale_karti.dart`, `screens/ihale/` |

## Bağlam

1. **Amaç ve kapsam:** İhale arama, inceleme, açma, düzenleme, silme, iptal ve takip. Teklif ve soru ekranları sonraki prompt'larda.
2. **Veri modelleri:** `Ihale`, `IhaleSarti`, `IhaleDurumu`, `IhaleSuzgeci`.
3. **Tablolar:** `ihale`, `ihale_sarti`, `favori_ihale`. Okuma `ihale_ozeti` görünümünden.
4. **Ekranlar:** E05, E06, E15, E16, E24.
5. **İşlemler ve iş kuralları:** G1-G9, G18, G19. Durum sunucudan gelir.
6. **Backend iletişimi:** `rpc('ihale_kaydet')`, `rpc('ihale_iptal')`, `rpc('teklif_sayisi')`, silme ve takip için tablo.
7. **Yetki:** `ihale.oku`, `ihale.yaz` ve sahiplik, `takip.yaz`.
8. **Hata ve doğrulama:** Form `core/dogrulama.dart` kullanır. Sunucunun kural mesajı formda gösterilir, yazılanlar silinmez.
9. **Diğer modüller:** Ürün türleri katalogdan gelir. Kapanan ihale teklif aralığını besler.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Liste ve arama

```text
docs/modules/tender.md dosyasını oku. Modelleri, ihale_repository'nin okuma metotlarını, IhaleKarti'nı ve
E05 ekranını yaz.

- Arama: kelimeyi turkceKucult ile küçült, % ve _ ve \ karakterlerini kaçır, arama_metni üzerinde like kullan (G7).
- Sayfalama: range ile 20'şer. Sıralama sabit olmalı: açıkta son_tarih artan, diğerlerinde azalan,
  eşitlikte id. Sabit olmazsa sayfalar arasında kayıt tekrar eder.
- Süzgeç değişince liste baştan yüklenir, önceki isteğin geç gelen yanıtı yok sayılır.
- Arama 400 ms bekler.
- IhaleKarti: görsel, başlık (en çok 2 satır), kurum, "Cerrahi eldiven, 5.000 çift", durum, "Son 20 gün".
  Son gün "Bugün son gün", 1 gün kala "Yarın son gün".

TESTLER
- test/birim/ihale_test.dart: fromJson, bilinmeyen durum değerinde anlaşılır hata, kalan gün metinleri.
- test/widget/ihale_test.dart: üç durum, süzgeç temizleme, 360 dp'de uzun başlık.
```

Kabul ölçütleri:

- [ ] "TANSİYON" ve "tansiyon" aynı sonucu veriyor.
- [ ] 20'den çok ihalede devamı yükleniyor, kayıt tekrarlanmıyor.

## Adım 2: İhale Detayı ve takip

```text
docs/modules/tender.md dosyasındaki E06 ve E24 bölümlerini oku, iki ekranı yaz.

- Düğmeleri modül dokümanındaki tabloya göre göster. Hangi düğmenin görüneceğine karar veren
  yan etkisiz bir fonksiyon yaz:
  ihaleDugmeleri(oturum, ihale, uygunUrunVar, teklifiVar, sonucSecildi) -> Set.
- Teklif sayısını yalnızca ihalenin kurumu için iste. Firma ve denetçi için bu çağrı yapılmamalı (G14).
- Firmanın teklifi var mı bilgisi teklif_ozeti görünümünden gelir. Teklif ekranları henüz geçici sayfadır.
- Takip düğmesi hemen değişir, hata olursa geri döner.
- Kullanıcı metnini yalnızca Text ile göster (G6).

TEST: ihaleDugmeleri için tablodaki her satır ayrı test.
```

Kabul ölçütleri:

- [ ] Dört rolle aynı ihale açılınca tablodaki düğmeler görünüyor.
- [ ] Firma hesabıyla ağ isteklerinde `teklif_sayisi` yok.

## Adım 3: İhale formu, silme ve iptal

```text
docs/modules/tender.md dosyasındaki E15 ve E16 bölümlerini ve docs/02'deki G1-G5, G8, G9, G18, G19
kurallarını oku. İki ekranı, kaydetme, silme ve iptal işlemlerini yaz.

- ihale_kaydet tek çağrıdır, şartlar aynı çağrıda dizi olarak gider. Ayrı istekle şart yazma.
- Kategori değişince seçili ürün türü sıfırlanır. Birim, miktar alanının yanında görünür.
- Yeni ihalede tarih seçici bugünden başlar. Kayıt reddedilirse sunucunun mesajı gösterilir,
  çünkü telefonun tarihi yanlış olabilir.
- Düzenlemede kategori ve ürün türü kilitlidir.
- Silme: delete().eq('id', id).select(), dönen liste boşsa YetkiHatasi.
- İptal: neden ister (10-500), pencere "Bu işlem geri alınamaz. Teklif tutarlarını göremezsiniz." der.
  Sunucu reddederse pencere ve yazılan neden yerinde kalır (NedenPenceresi).

TESTLER
- test/widget/ihale_test.dart içine: form sınırları, kategori değişince ürünün sıfırlanması.
- test/backend/ihale_test.dart: modül dokümanındaki G1-G9, G18 ve G19 senaryoları, sınırın altı ve üstü.
  Yazma izni olmayan kurum ve başka kurum denemeleri.
```

Kabul ölçütleri:

- [ ] Kurum ihale açınca aynı kategoride ürünü olan firmanın `bildirim` tablosunda satır oluşuyor.
- [ ] Şartlardan biri hatalıysa ihale de kaydedilmiyor.
- [ ] Bütün backend testleri geçiyor.
