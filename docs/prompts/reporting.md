# Prompt: Raporlar ve İşlem Kayıtları

| | |
|---|---|
| Faz | 8 |
| Ön koşul | [bid](bid.md), [user-management](user-management.md) |
| Gereksinim | F21, F22 / G24, G25, G26 |
| Modül | [reporting](../modules/reporting.md) |
| Üretilen | `models/rapor.dart`, `models/islem_kaydi.dart`, `repositories/rapor_repository.dart`, `repositories/kayit_repository.dart`, `providers/rapor_provider.dart`, `widgets/cubuk_grafik.dart`, `screens/denetim/` |

## Bağlam

1. **Amaç ve kapsam:** Yönetici ve denetçi genel durumu ve işlem geçmişini görür. Hiçbir şeyi değiştiremez.
2. **Veri modelleri:** `RaporOzeti`, `IslemKaydi`.
3. **Tablolar:** `islem_kaydi`. Rapor, veritabanı fonksiyonunda hesaplanır.
4. **Ekranlar:** E29, E30.
5. **İşlemler ve iş kuralları:** G26: fiyat yazmaz, teklif kayıtları ihale kapanana kadar gelmez. Raporda firma adı ve tutar yoktur.
6. **Backend iletişimi:** `rpc('rapor_ozeti')`, `islem_kaydi` tablosundan okuma.
7. **Yetki:** `rapor.oku`, `kayit.oku`.
8. **Hata ve doğrulama:** Boş dönem ayrı mesaj gösterir. Sıfıra bölme olmaz, oran yerine "-" yazar.
9. **Diğer modüller:** Kayıtları diğer modüllerin veritabanı fonksiyonları üretir.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Raporlar

**Bitince:** Yönetici ve denetçi seçilen dönemin ihale sayılarını ve grafiklerini görür.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/rapor.dart` | Yeni | `RaporOzeti`, `RaporDonemi` ve dönemin başlangıç günü |
| `lib/repositories/rapor_repository.dart` | Genişler | `rapor(donem)`, `aralik(ilkGun, sonGun)` |
| `lib/providers/rapor_provider.dart` | Yeni | `raporDonemiProvider`, `raporProvider` |
| `lib/core/bicim.dart` | Genişler | `ayYaz`, `ondalikYaz` |
| `lib/widgets/cubuk_grafik.dart` | Yeni | Paketsiz yatay çubuklar, değer yazıyla da görünür |
| `lib/screens/denetim/raporlar_screen.dart` | Yeni | E30 |
| `lib/core/router.dart` | Genişler | E30 |
| `test/birim/rapor_test.dart` | Yeni | Dönem başlangıcı, sıfıra bölme, oran ve ortalama |
| `test/widget/rapor_test.dart` | Yeni | Dönem değişimi, boş dönem, sıfır değerli çubuk |
| `test/backend/rapor_test.dart` | Genişler | Bilinen ihalelerle sayılar, yetkisiz roller |

### İş sırası

1. Model ve dönem hesabı. Ay sonu taşması birim testinde denenir: 31 Ağustos'tan 6 ay öncesi şubatın son günüdür.
2. Repository. Bugünün tarihi sunucudan alınır.
3. Çubuk grafik, tek başına denenebilen bir parça olarak.
4. Ekran: dönem seçimi, sayı kartları, iki grafik.
5. Backend testi. Sayıları bilinen ihaleler açılır ve fark ölçülür.

### Verilecek prompt

```text
docs/modules/reporting.md dosyasını oku. E30 ekranını ve CubukGrafik parçasını yaz.

- Grafik paketi ekleme. Yatay çubuk, solda ad, sağda değer. En uzun çubuk en büyük değerdir,
  değerler 0 ise çubuk çizilmez.
- Kategori çubukları kategorinin renginde. Değer her zaman yazıyla da görünür.
- Dönem değişince eski rapor ekranda kalır, yenisi gelince değişir.
- Ayların sırası boş ayları da içerir, atlanan ay yanıltıcı olur.

TEST: test/backend/rapor_test.dart: bilinen ihalelerle sayılar, kurum ve firma çağıramaz.
test/widget/rapor_test.dart: boş dönem, sıfır değerler, 360 dp.
```

### Kontrol

```
flutter test test/birim/rapor_test.dart test/widget/rapor_test.dart
flutter test test/backend/rapor_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

`denetci` ile Raporlar'daki kapalı ihale sayısı, İhaleler ekranında Kapalı süzgeciyle sayılan ihalelerle karşılaştırılır.

### Kabul ölçütleri

- [ ] Örnek veride rapordaki toplam, İhaleler ekranındaki sayıyla tutuyor.

## Adım 2: İşlem Kayıtları

**Bitince:** Kimin ne zaman ne yaptığı izlenir. Açık ihaleye verilen teklif burada da görünmez.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/islem_kaydi.dart` | Yeni | `IslemKaydi`, `KayitSuzgeci`, 18 işlem kodunun Türkçe adı |
| `lib/repositories/kayit_repository.dart` | Yeni | `kayitlar(suzgec, atla:)`, gün sınırı Türkiye saatiyle |
| `lib/providers/rapor_provider.dart` | Genişler | `kayitlarProvider` |
| `lib/core/bicim.dart` | Genişler | `saatYaz` |
| `lib/screens/denetim/kayitlar_screen.dart` | Yeni | E29 |
| `lib/core/router.dart` | Genişler | E29 |
| `test/birim/rapor_test.dart` | Genişler | Her işlem kodunun adı vardır |
| `test/widget/kayit_test.dart` | Yeni | Günlere ayırma, süzgeçler, ihaleye gitme |
| `test/backend/rapor_test.dart` | Genişler | Gün süzgeci, sayfalar, silme ve değiştirme denemesi |
| `test/backend/gizlilik_test.dart` | Aynı kalır | Teklif kaydının ne zaman göründüğü Faz 2'de yazıldı, burada yeniden çalıştırılır |

Teklif kaydının görünürlüğü:

| İhale | Denetçi ve yönetici `teklif.` kaydını görür mü? |
|---|---|
| Açık | Hayır |
| Kapalı | Evet, fiyat yazmadan |
| İptal | Hiçbir zaman |

### İş sırası

1. Model ve kod adları. Liste modül dokümanındaki tabloyla testte karşılaştırılır.
2. Repository ve süzgeç. Gece yarısının iki yanındaki kayıt ayrıca denenir.
3. Ekran: gün başlıkları, süzgeçler, devamını yükleme.
4. Gizlilik testleri.

### Verilecek prompt

```text
docs/modules/reporting.md dosyasındaki E29 ve "Kaydedilen işlemler" bölümlerini oku, ekranı yaz.

- İşlem kodları Türkçe ada çevrilir: "ihale.iptal" -> "İhale iptal edildi". Bilinmeyen kod aynen yazılır.
- Kayıtlar güne göre başlıklarla gruplanır.
- Gizlenen teklif kayıtları için "bazı kayıtlar gizli" gibi bir not yazma, bu da teklif geldiğini belli eder.

TEST: test/backend/gizlilik_test.dart içine: açık ihaledeki teklif kaydı görünmez, kapanınca görünür,
iptalde hiç görünmez, hiçbir açıklamada test teklifinin fiyatı geçmez, kayıt silinemez ve değiştirilemez.
```

### Kontrol

```
flutter test test/birim/rapor_test.dart test/widget/kayit_test.dart
flutter test test/backend/rapor_test.dart test/backend/gizlilik_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

`firma1` açık ihaleye teklif verir, `denetci` İşlem Kayıtları'nı açar. Teklife ait hiçbir satır ve "gizli kayıt var" gibi bir not görünmemelidir.

### Kabul ölçütleri

- [ ] Denetçi hesabıyla açık ihaleye verilen teklifin hiçbir izi görünmüyor.
