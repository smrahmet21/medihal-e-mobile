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

Kabul ölçütleri:

- [ ] Örnek veride rapordaki toplam, İhaleler ekranındaki sayıyla tutuyor.

## Adım 2: İşlem Kayıtları

```text
docs/modules/reporting.md dosyasındaki E29 ve "Kaydedilen işlemler" bölümlerini oku, ekranı yaz.

- İşlem kodları Türkçe ada çevrilir: "ihale.iptal" -> "İhale iptal edildi". Bilinmeyen kod aynen yazılır.
- Kayıtlar güne göre başlıklarla gruplanır.
- Gizlenen teklif kayıtları için "bazı kayıtlar gizli" gibi bir not yazma, bu da teklif geldiğini belli eder.

TEST: test/backend/gizlilik_test.dart içine: açık ihaledeki teklif kaydı görünmez, kapanınca görünür,
iptalde hiç görünmez, hiçbir açıklamada test teklifinin fiyatı geçmez, kayıt silinemez ve değiştirilemez.
```

Kabul ölçütleri:

- [ ] Denetçi hesabıyla açık ihaleye verilen teklifin hiçbir izi görünmüyor.
