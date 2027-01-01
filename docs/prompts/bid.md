# Prompt: Kapalı Teklif

| | |
|---|---|
| Faz | 6, projenin ana özelliği |
| Ön koşul | [tender](tender.md) |
| Gereksinim | F14, F16, F17 / G10-G16, G19, G23, G25 |
| Modül | [bid](../modules/bid.md) |
| Üretilen | `models/teklif.dart`, `repositories/teklif_repository.dart`, `providers/teklif_provider.dart`, `screens/teklif/`, `widgets/teklif_karti.dart` |

## Bağlam

1. **Amaç ve kapsam:** Teklif verme, değiştirme, geri çekme, kapanınca karşılaştırma ve kazanan seçme. Fiyat aralığı [price-range](price-range.md) içindedir.
2. **Veri modelleri:** `Teklif`, `SartYaniti`, `TeklifSonucu`, `IhaleSonucu`.
3. **Tablolar:** `teklif`, `teklif_sart_yaniti`, `ihale_sonucu`. Okuma `teklif_ozeti` görünümünden.
4. **Ekranlar:** E17, E18, E21, E22, E23.
5. **İşlemler ve iş kuralları:** G10-G16, G19, G23, G25. Asıl kontrol veritabanı fonksiyonlarındadır.
6. **Backend iletişimi:** `rpc('teklif_ver')`, `rpc('teklif_geri_cek')`, `rpc('kazanan_sec')`. Tabloya doğrudan yazma izni yoktur.
7. **Yetki:** Kim hangi teklifi görür, `docs/02` "Kim neyi görür?" tablosu. Satır güvenliği uygular, uygulama süzmez.
8. **Hata ve doğrulama:** Görülemeyen teklif "Teklif bulunamadı." der, yetkiden söz etmez.
9. **Diğer modüller:** Ürünler katalogdan, ihale ve şartları ihale modülünden gelir. Sonuç bildirimi veritabanında üretilir.
10. **Test senaryoları:** Modül dokümanının son bölümü. Gizlilik testleri atlanamaz.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Teklif Formu

```text
docs/modules/bid.md dosyasını ve docs/04 "teklif_ver adımları" bölümünü oku. Modelleri, teklif_repository'yi
ve E21 ekranını yaz.

- Fiyat alanı paraOku ile kuruşa çevrilir. Toplam = miktar x kuruş, int olarak hesaplanır (K3).
- Yazarken geçersiz ara değerde ("48,") hata gösterme, toplamı gizle. Hata gönderince çıkar.
- Her şart Karşılıyor veya Karşılamıyor diye yanıtlanır, ön seçim yoktur. Eksikse o şarta kaydır (G23).
- Var olan teklifte form dolu açılır, düğme "Teklifi güncelle" olur, Geri çek görünür.
- Alttaki gizlilik cümlesinde ihalenin gerçek son tarihi yazar.
- Teklif aralığı kartı için yer bırak, içi sonraki prompt'ta.
- Fiyatı loga, hata metnine ve yönlendirme adresine yazma (K6).

TESTLER
- test/birim/teklif_test.dart: modeller, şart özeti, sıralama.
- test/widget/teklif_test.dart: toplam hesabı, eksik şart, dolu form, gönderirken kapalı düğme.
- test/backend/teklif_test.dart: G10, G11, G12, G13, G23 senaryoları.
```

Kabul ölçütleri:

- [ ] 48,50 TL ve 5.000 çift için 242.500,00 TL görünüyor.
- [ ] Aynı firma iki kez gönderince tabloda tek satır var.

## Adım 2: Tekliflerim ve Teklif Detayı

```text
docs/modules/bid.md dosyasındaki E22 ve E23 bölümlerini oku, iki ekranı yaz.

- Teklif verilince, değişince ve geri çekilince Tekliflerim, İhale Detayı ve form yenilenir.
- Detay boş dönerse "Teklif bulunamadı." göster. "Yetkiniz yok" yazma, teklifin varlığını belli eder (G14).
- Düzenle ve Geri çek yalnızca sahibi için ve ihale açıkken görünür.

TEST: üç sekme, iptal edilen ihalenin etiketi, başkasının teklif adresi.
```

Kabul ölçütleri:

- [ ] Başka firmanın teklif adresi elle açılınca "Teklif bulunamadı." yazıyor.

## Adım 3: Gelen Teklifler ve Kazanan Seçimi

```text
docs/modules/bid.md dosyasındaki E17 ve E18 bölümlerini ve docs/04 "kazanan_sec adımları" bölümünü oku.
İki ekranı yaz.

- İhale kapalı değilse teklif listesi istenmez, ekrana hangi gün açılacağı yazılır. İptal edildiyse
  nedeni yazılır (G15, G19).
- Kaç şartın karşılandığı tek istekle gelsin, her teklif için ayrı istek atma.
- Kazanan seçiminde OnayPenceresi firma adını ve "Bu seçim değiştirilemez." cümlesini gösterir (G16).
- Denetçi aynı listeyi düğmesiz görür (G25).
- Seçimden sonra İhalelerim, Gelen Teklifler ve İhale Detayı yenilenir.

TEST: test/backend/kazanan_test.dart, modül dokümanındaki "Kazanan" senaryoları.
```

Kabul ölçütleri:

- [ ] İki firma ve bir kurumla bütün akış elle denendi: teklif, kapanış, seçim, iki farklı sonuç.
- [ ] Kaybeden firmanın hiçbir ekranında kazananın adı ve fiyatı yok.

## Adım 4: Gizlilik denetimi

```text
Bu adımda özellik ekleme. docs/02 "Kim neyi görür?" tablosunu oku ve kodu buna karşı denetle.

1. test/backend/gizlilik_test.dart dosyasını tablonun her hücresini kapsayacak şekilde tamamla.
   Her rol için üç yol dene: teklif tablosu, teklif_ozeti görünümü, kimlikle tek satır.
   Üç ihale durumu: açık, kapalı, iptal.
2. Dolaylı sızıntıları ara ve her biri için test yaz: teklif_sayisi, teklif_araligi, ihale_ozeti,
   bildirim metinleri, islem_kaydi, ana_sayfa_ozeti, rapor_ozeti, silinemeyen ürün mesajı, hata mesajları,
   API'nin tahmini satır sayısı.
3. lib/ içinde fiyatın loga, adrese veya hata metnine yazıldığı yer var mı bak.

BİTİNCE
Bulduğun her açığı şöyle yaz: kim, hangi yoldan, neyi görüyor, düzeltme önerisi. Bulamadıysan
hangi yolları denediğini listele. Düzeltmeyi onay almadan yapma.
```

Kabul ölçütleri:

- [ ] Tablonun her hücresi bir testle eşleşiyor.
- [ ] Bozma denemesi: `teklif_inceleyebilir` içindeki durum kontrolü test projesinde kaldırılınca testler kalıyor.
