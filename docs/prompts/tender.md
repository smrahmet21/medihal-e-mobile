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

**Bitince:** Herkes ihaleleri arar, süzer ve aşağı indikçe devamını yükler.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/ihale.dart` | Yeni | `Ihale`, `IhaleSarti`, `IhaleSuzgeci`, kalan gün metni |
| `lib/repositories/ihale_repository.dart` | Yeni | `ara(suzgec, atla:)`, 20'şer kayıt |
| `lib/providers/ihale_provider.dart` | Yeni | `ihalelerProvider`, her süzgecin listesi ayrıdır |
| `lib/widgets/urun_gorseli.dart` | Yeni | Ürün fotoğrafı, yoksa kategori renginde simge |
| `lib/widgets/ihale_karti.dart` | Yeni | Listelerdeki ihale kartı |
| `lib/widgets/kart_listesi.dart` | Genişler | Listenin altında devam göstergesi |
| `lib/widgets/suzgec_alani.dart` | Genişler | Yalnızca kimlik değil, her türden değer seçilebilir |
| `lib/widgets/uc_durum.dart` | Genişler | Süzgeç değişince eski liste gösterilmez, yenilemede gösterilir |
| `lib/screens/ihale/ihaleler_screen.dart` | Yeni | E05 |
| `lib/core/router.dart` | Genişler | E05 |
| `test/birim/ihale_test.dart` | Yeni | `fromJson`, kalan gün metinleri |
| `test/widget/ihale_test.dart` | Yeni | Liste, süzgeç, sayfalama |
| `test/backend/ihale_test.dart` | Yeni | Türkçe arama, süzgeçler, sayfalar arası tekrar olmaması |

### İş sırası

1. Model ve birim testi.
2. Arama sorgusu. Kelime küçültülür, özel karakterler kaçırılır, sıralamaya kimlik de eklenir.
3. Sağlayıcı ve sonraki sayfa.
4. Görsel, kart, ekran.
5. Testler. Sayfalama testi aynı tarihli 45 ihaleyle yapılır, çünkü tekrar yalnızca eşit tarihte ortaya çıkar.

### Verilecek prompt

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

### Kontrol

```
flutter test test/birim/ihale_test.dart test/widget/ihale_test.dart
flutter test test/backend/ihale_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

| Aranan | Bulunması gereken |
|---|---|
| `TANSİYON`, `tansiyon` | Aynı ihaleler |
| `istanbul` | Kurum adında "İstanbul" geçenler |
| `%` | Yalnızca metninde `%` geçenler, hepsi değil |

### Kabul ölçütleri

- [ ] "TANSİYON" ve "tansiyon" aynı sonucu veriyor.
- [ ] 20'den çok ihalede devamı yükleniyor, kayıt tekrarlanmıyor.

## Adım 2: İhale Detayı ve takip

**Bitince:** İhalenin bütün bilgisi görünür. Her rol yalnızca yapabileceği işin düğmesini görür.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/ihale_detayi.dart` | Yeni | `IhaleDetayi`, `IhaleDugmesi`, `ihaleDugmeleri(...)` |
| `lib/models/teklif_sonucu.dart` | Yeni | `TeklifSonucu`: bekliyor, kazandı, kaybetti |
| `lib/repositories/ihale_repository.dart` | Genişler | `detay`, `soruSayisi`, `teklifSayisi`, `tekliflerininSonuclari`, `takipEdilenler`, `takipEt`, `takibiBirak` |
| `lib/providers/ihale_provider.dart` | Genişler | `ihaleDetayiProvider`, `ihaleDugmeleriProvider`, `takipProvider`, `takipEttiklerimProvider` |
| `lib/widgets/etiketler.dart` | Genişler | `UyariEtiketi`: "Teklif vermediniz", "Sonuç bekliyor" |
| `lib/screens/ihale/ihale_detay_screen.dart` | Yeni | E06 |
| `lib/screens/ihale/takip_ettiklerim_screen.dart` | Yeni | E24 |
| `lib/screens/profil/ayarlar_screen.dart` | Genişler | Son satır telefonun gezinme çubuğunun altında kalmaz. Bu kural artık her ekran testinde vardır |
| `lib/core/router.dart` | Genişler | E06 ve E24 |
| `test/birim/ihale_test.dart` | Genişler | Düğme tablosunun her satırı |
| `test/widget/ihale_test.dart` | Genişler | Detay, takip, geri dönen düğme |
| `test/backend/ihale_test.dart` | Genişler | Takip ve teklif sayısı yetkileri |

### İş sırası

1. `ihaleDugmeleri` fonksiyonu ve testi. Ekran yazılmadan önce tablo doğrulanır.
2. Detay sorgusu: ihale, şartlar ve seçim bilgisi tek istekte.
3. Detay sağlayıcısı. Soru sayısı, teklif sayısı ve firmanın sonucu birlikte istenir, teklif sayısı yalnızca ihalenin kurumu için.
4. Detay ekranı.
5. Takip düğmesi ve E24.

### Verilecek prompt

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

### Kontrol

```
flutter test test/birim/ihale_test.dart test/widget/ihale_test.dart
flutter test test/backend/ihale_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Aynı açık ihale sırayla `kurum1`, `firma1` ve `denetci` hesabıyla açılır. Kurum teklif sayısını ve İhaleyi iptal et düğmesini, firma Teklif ver düğmesini görür, denetçi düğme görmez.

### Kabul ölçütleri

- [ ] Dört rolle aynı ihale açılınca tablodaki düğmeler görünüyor.
- [ ] Firma hesabıyla ağ isteklerinde `teklif_sayisi` yok.

## Adım 3: İhale formu, silme ve iptal

**Bitince:** Kurum ihale açar, yayınlanmadan önce düzenler veya siler, açıkken nedeniyle iptal eder.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/repositories/ihale_repository.dart` | Genişler | `kurumunIhaleleri`, `kaydet`, `iptalEt`, `sil` |
| `lib/providers/ihale_provider.dart` | Genişler | `ihalelerimProvider`: liste ve kurumun bütün işlemleri |
| `lib/models/ihale.dart` | Genişler | `IhaleTaslagi`, `SonucluIhale` |
| `lib/core/dogrulama.dart` | Genişler | `sart` |
| `lib/core/tema.dart` | Genişler | Üst çubuktaki sekmeler |
| `lib/widgets/tarih_alani.dart` | Yeni | Takvim açan alan |
| `lib/widgets/neden_penceresi.dart` | Yeni | Neden yazdıran pencere, hata olursa yazılan kalır |
| `lib/widgets/tehlikeli_dugme.dart` | Yeni | Silme ve iptalin kırmızı çerçeveli düğmesi |
| `lib/widgets/form_sayfasi.dart` | Genişler | Sil düğmesi ortak parçadan gelir |
| `lib/screens/ihale/ihalelerim_screen.dart` | Yeni | E15 |
| `lib/screens/ihale/ihale_formu_screen.dart` | Yeni | E16, açma ve düzenleme aynı ekran |
| `lib/core/router.dart` | Genişler | E15 ve E16 |
| `test/widget/ihale_test.dart` | Genişler | Form sınırları, silme, iptal |
| `test/backend/ihale_test.dart` | Genişler | G1-G9, G18, G19 |

İhalenin durumuna göre yapılabilecekler:

| Durum | Düzenle | Sil | İptal et |
|---|---|---|---|
| Yakında | Evet, kategori ve ürün hariç | Evet | Hayır |
| Açık | Hayır | Hayır | Evet, nedeniyle |
| Kapalı, iptal | Hayır | Hayır | Hayır |

### İş sırası

1. Repository ve sağlayıcıdaki yazma işlemleri.
2. Ortak parçalar: tarih alanı, neden penceresi, tehlikeli düğme.
3. İhale formu. Şartlar formun içinde dizi olarak tutulur, tek çağrıyla gider.
4. İhalelerim ve sekmeleri.
5. Detaydaki silme ve iptal düğmelerini bağla.
6. Backend testleri. Sınırlar hem formda hem veritabanında denenir.

### Verilecek prompt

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

### Kontrol

```
flutter test test/birim/ihale_test.dart test/widget/ihale_test.dart
flutter test test/backend/ihale_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Emülatörde `kurum1` ile yayın tarihi yarın olan üç şartlı bir ihale açılır, düzenlenir ve silinir. İkinci ihale bugün yayınlanır ve iptal edilir. Bildirim ekranı Faz 8'de geleceği için oluşan satıra Table Editor'den bakılır.

### Kabul ölçütleri

- [ ] Kurum ihale açınca aynı kategoride ürünü olan firmanın `bildirim` tablosunda satır oluşuyor.
- [ ] Şartlardan biri hatalıysa ihale de kaydedilmiyor.
- [ ] Bütün backend testleri geçiyor.
