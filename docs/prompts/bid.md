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

**Bitince:** Firma açık ihaleye teklif verir, değiştirir ve geri çeker. Fiyatını kendisinden başkası göremez.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/teklif.dart` | Yeni | `Teklif`, `SartYaniti`, `TeklifDetayi`, formun gönderdiği `TeklifTaslagi` |
| `lib/repositories/teklif_repository.dart` | Yeni | `ver`, `geriCek`, `firmaninTeklifi` |
| `lib/providers/teklif_provider.dart` | Yeni | `teklifFormuProvider`: ihale, firmanın uygun ürünleri ve varsa eski teklifi. `tekliflerimProvider`: `ver` ve `geriCek` |
| `lib/core/bicim.dart` | Genişler | `tutarYaz`: kuruşu form alanına geri yazar |
| `lib/core/dogrulama.dart` | Genişler | `teklifAciklamasi`, `sartAciklamasi` |
| `lib/widgets/secim_alani.dart` | Yeni | Karşılıyor ve Karşılamıyor seçimi, ön seçimsiz |
| `lib/widgets/bolum_karti.dart` | Yeni | Başlıklı kutu, ihale özeti için |
| `lib/widgets/onay_penceresi.dart` | Genişler | Geri çekme sorusu, form ve detay aynı metni kullanır |
| `lib/screens/teklif/teklif_formu_screen.dart` | Yeni | E21 |
| `lib/core/router.dart` | Genişler | E21 |
| `test/birim/teklif_test.dart` | Yeni | Modeller, şart özeti, sıralama |
| `test/widget/teklif_test.dart` | Yeni | Formun davranışı |
| `test/backend/teklif_test.dart` | Yeni | G10, G11, G12, G13, G20, G22, G23 |

Gönder düğmesine basınca olanlar:

```mermaid
sequenceDiagram
    participant F as Teklif Formu
    participant P as tekliflerimProvider
    participant R as TeklifRepository
    participant V as teklif_ver
    F->>F: Alanları kontrol et, 48,50 TL'yi 4850 kuruşa çevir
    F->>P: ver(ihaleId, taslak)
    P->>R: ver(ihaleId, taslak)
    R->>V: rpc
    V->>V: Yetki, durum, ürün, sınırlar, şartlar
    alt Kural bozuk
        V-->>F: Türkçe mesaj ve kural numarası
        F->>F: Mesajı göster, yazılanları koru
    else Uygun
        V-->>P: Tamam
        P->>P: Tekliflerim, ihale detayı ve takip listesini yenile
    end
```

### İş sırası

1. Modeller ve birim testi. Para her yerde `int` kuruştur.
2. Repository: `ver`, `geriCek`, `firmaninTeklifi`.
3. Form sağlayıcısı, formun ihtiyacı olan üç veriyi birlikte getirir.
4. Form ekranı: özet, ürün, fiyat ve toplam, teslim süresi, açıklama, şartlar, gizlilik cümlesi.
5. Dolu açılan form ve Geri çek.
6. Backend testleri. Aynı anda gönderilen iki teklif de denenir, tek satır kalmalıdır.

### Verilecek prompt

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

### Kontrol

```
flutter test test/birim/teklif_test.dart test/widget/teklif_test.dart
flutter test test/backend/teklif_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

| Fiyat alanına yazılan | Beklenen |
|---|---|
| `48,50` | Toplam 242.500,00 TL (5.000 çift için) |
| `48,` | Hata yok, toplam gizli |
| `1.250,00` | Gönderince "Tutarı 48,50 biçiminde yazın, binlik ayırıcı kullanmayın." |
| `0` | Gönderince "Birim fiyat 0,01 ile 10.000.000 TL arasında olmalı." |

### Kabul ölçütleri

- [ ] 48,50 TL ve 5.000 çift için 242.500,00 TL görünüyor.
- [ ] Aynı firma iki kez gönderince tabloda tek satır var.

## Adım 2: Tekliflerim ve Teklif Detayı

**Bitince:** Firma bütün tekliflerini ve sonucunu görür. Başkasının teklif adresini açan kişi hiçbir şey öğrenemez.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/repositories/teklif_repository.dart` | Genişler | `firmaninTeklifleri`, `detay` |
| `lib/providers/teklif_provider.dart` | Genişler | `teklifDetayiProvider`, listelerin yenilenmesi |
| `lib/core/bicim.dart` | Genişler | `zamanYaz`: verilme ve güncellenme zamanı |
| `lib/widgets/teklif_karti.dart` | Yeni | İki listede kullanılan teklif kartı |
| `lib/widgets/etiketler.dart` | Genişler | `SonucEtiketi`, iptal edilen ihalede "İhale iptal edildi" yazar |
| `lib/widgets/alt_islemler.dart` | Yeni | Detay sayfasının altında sabit duran düğmeler |
| `lib/screens/teklif/tekliflerim_screen.dart` | Yeni | E22, üç sekme |
| `lib/screens/teklif/teklif_detay_screen.dart` | Yeni | E23 |
| `lib/screens/ihale/ihale_detay_screen.dart` | Genişler | Alttaki düğmeler ve kutular ortak parçalara taşınır |
| `lib/core/router.dart` | Genişler | E22 ve E23 |
| `test/widget/teklif_test.dart` | Genişler | Sekmeler, iptal etiketi, başkasının adresi |

### İş sırası

1. Okuma sorguları. Boş dönen detay "Teklif bulunamadı." olur.
2. Kart ve sonuç etiketi.
3. Tekliflerim ve sekmeleri.
4. Detay ekranı, Düzenle ve Geri çek düğmeleri.
5. Geri çekince detay sayfasının kapanması. Kapanmazsa silinmiş teklifi gösterir.

### Verilecek prompt

```text
docs/modules/bid.md dosyasındaki E22 ve E23 bölümlerini oku, iki ekranı yaz.

- Teklif verilince, değişince ve geri çekilince Tekliflerim, İhale Detayı ve form yenilenir.
- Detay boş dönerse "Teklif bulunamadı." göster. "Yetkiniz yok" yazma, teklifin varlığını belli eder (G14).
- Düzenle ve Geri çek yalnızca sahibi için ve ihale açıkken görünür.

TEST: üç sekme, iptal edilen ihalenin etiketi, başkasının teklif adresi.
```

### Kontrol

```
flutter test test/widget/teklif_test.dart
```

`firma1` bir teklif verir, teklifin adresi `firma2` hesabında açılır. Ekranda yalnızca "Teklif bulunamadı." yazar. Hiç var olmayan bir kimlikle de aynı yazı çıkmalıdır, yoksa iki durum ayırt edilebilir.

### Kabul ölçütleri

- [ ] Başka firmanın teklif adresi elle açılınca "Teklif bulunamadı." yazıyor.

## Adım 3: Gelen Teklifler ve Kazanan Seçimi

**Bitince:** İhale kapanınca kurum teklifleri karşılaştırır ve kazananı seçer. Her firma yalnızca kendi sonucunu öğrenir.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/teklif.dart` | Genişler | `GelenTeklif`, `TeklifSirasi`, `IhaleSonucu` |
| `lib/models/ihale_detayi.dart` | Genişler | Teklif yoksa Kazananı seç görünmez |
| `lib/repositories/teklif_repository.dart` | Genişler | `ihaleninTeklifleri`, `ihaleSonucu`, `kazananSec` |
| `lib/providers/teklif_provider.dart` | Genişler | `gelenTekliflerProvider`, ihale kapalı değilse teklif istemez |
| `lib/providers/ihale_provider.dart` | Genişler | Düğme hesabına teklif sayısı da verilir |
| `lib/widgets/etiketler.dart` | Genişler | `KazananEtiketi`, `BilgiEtiketi` ("En düşük fiyat") |
| `lib/widgets/form_sayfasi.dart` | Genişler | Göndermeden önce onay |
| `lib/screens/teklif/gelen_teklifler_screen.dart` | Yeni | E17 |
| `lib/screens/teklif/kazanan_screen.dart` | Yeni | E18 |
| `lib/core/router.dart` | Genişler | E17 ve E18 |
| `test/widget/teklif_test.dart` | Genişler | Sıralama, etiketler, seçim onayı |
| `test/backend/kazanan_test.dart` | Yeni | Seçim kuralları, aynı anda iki seçim |

Aynı ihaleye bakan hesapların gördüğü:

| Hesap | Açıkken | Kapanınca | Seçimden sonra |
|---|---|---|---|
| İhalenin kurumu | Yalnızca teklif sayısı | Bütün teklifler | Teklifler, kazanan, gerekçe |
| Teklif veren firma | Kendi teklifi | Kendi teklifi | Kendi sonucu |
| Başka firma | Hiçbir şey | Hiçbir şey | Hiçbir şey |
| Denetçi | Hiçbir şey | Bütün teklifler, düğmesiz | Teklifler, kazanan, gerekçe |
| Yönetici | Hiçbir şey | Hiçbir şey | Hiçbir şey |

### İş sırası

1. Modeller ve sıralama: fiyata göre, teslim süresine göre.
2. Tek istekle teklifler ve karşılanan şart sayısı.
3. Gelen Teklifler: önce kapalı olmayan ihalenin yazıları, sonra liste.
4. Kazanan Seçimi: seçim, gerekçe, onay.
5. Seçimden sonra yenilenecek listeler.
6. Backend testleri.

### Verilecek prompt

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

### Kontrol

```
flutter test test/birim/teklif_test.dart test/widget/teklif_test.dart
flutter test test/backend/kazanan_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Emülatörde bütün akış: `kurum1` ihale açar, `firma1` ve `firma2` teklif verir, ihalenin tarihi panelden geriye alınır, `kurum1` kazananı seçer. İki firmanın Tekliflerim ekranında farklı sonuç yazar.

### Kabul ölçütleri

- [ ] İki firma ve bir kurumla bütün akış elle denendi: teklif, kapanış, seçim, iki farklı sonuç.
- [ ] Kaybeden firmanın hiçbir ekranında kazananın adı ve fiyatı yok.

## Adım 4: Gizlilik denetimi

**Bitince:** Teklifin hiçbir yoldan sızmadığı testle gösterilmiştir. Bulunan ya da bulunmayan her şey yazılıdır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `test/backend/gizlilik_test.dart` | Genişler | "Kim neyi görür?" tablosunun bütün hücreleri ve dolaylı yollar |
| `docs/prompts/prompt-log.md` | Genişler | Denenen yollar, bulunan açıklar, bilinen sınırlar |

`lib/` ve `supabase/` içinde değişiklik beklenmez. Açık bulunursa önce yazılır, onaydan sonra ayrı adımda düzeltilir.

### İş sırası

1. Tablonun hücrelerini listele, her birinin yanına testini yaz. Boş kalan hücre eksik testtir.
2. Doğrudan yolları dene: tablo, görünüm, kimlikle tek satır.
3. Dolaylı yolları dene. Soru hep aynıdır: bu yanıt, teklif verilen ihale ile verilmeyeni ayırt ettirir mi?
4. `lib/` içinde fiyatın loga, adrese veya hata metnine yazıldığı yeri ara.
5. Kuralı test projesinde boz, testlerin kaldığını gör, geri al.

### Verilecek prompt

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

### Kontrol

```
flutter test test/backend/gizlilik_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Bozma denemesi yalnızca test projesinde yapılır. Geri aldıktan sonra testler yeniden çalıştırılır, hepsi geçmeden adım bitmiş sayılmaz.

### Kabul ölçütleri

- [ ] Tablonun her hücresi bir testle eşleşiyor.
- [ ] Bozma denemesi: `teklif_inceleyebilir` içindeki durum kontrolü test projesinde kaldırılınca testler kalıyor.
