# Prompt: Ürün, Firma ve Kategori

| | |
|---|---|
| Faz | 4 (Adım 1-2), 7 (Adım 3) |
| Ön koşul | [authentication](authentication.md) |
| Gereksinim | F06, F07, F08 / G3, G9, G10 |
| Modül | [product-catalog](../modules/product-catalog.md) |
| Üretilen | `repositories/katalog_repository.dart`, `urun_repository.dart`, `firma_repository.dart`, `providers/katalog_provider.dart`, `urun_provider.dart`, `firma_provider.dart`, `screens/firma/`, `screens/yonetim/kategoriler_screen.dart` |

## Bağlam

1. **Amaç ve kapsam:** Firma ürünlerini yönetir, herkes firmaları inceler, yönetici kategorileri yönetir.
2. **Veri modelleri:** `Kategori`, `UrunTuru`, `Urun`, `Firma`, `Sehir`. Alanları modül dokümanında.
3. **Tablolar:** `kategori`, `urun_turu`, `urun`, `firma`, `sehir`.
4. **Ekranlar:** E08, E09, E19, E20, E28.
5. **İşlemler ve iş kuralları:** Ürün adı 2-120, açıklama 1-500 karakter. Teklifte kullanılmış ürün silinmez, kategorisi değişmez. Kategori silinmez, pasif yapılır.
6. **Backend iletişimi:** Tablolara doğrudan erişim, satır güvenliği korur. Yazma sonrası `.select()`.
7. **Yetki:** `urun.yaz` ve sahiplik, `firma.oku`, `kategori.yonet`.
8. **Hata ve doğrulama:** `23503` "Bu ürünle verilmiş teklif var, silinemez.", `23505` "Bu adda bir kategori zaten var."
9. **Diğer modüller:** Kategori ve ürün türü sağlayıcısını ihale formu, firmanın ürünlerini teklif formu kullanacak.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Ürünlerim ve Ürün Formu

```text
docs/modules/product-catalog.md dosyasını oku. E19 ve E20'yi yaz.

- Modeller, katalog_repository, urun_repository ve sağlayıcıları.
- Kategori ve ürün türleri oturum boyunca bellekte kalır, aşağı çekince yenilenir.
- Ürün eklenince, değişince veya silinince liste yenilenir. Elle listeye ekleme yapma.
- Ürün formunda kategori listesinde yalnızca aktif kategoriler çıkar. Düzenlenen ürünün kategorisi
  pasifse o da listede görünür.
- Silme OnayPenceresi ister.

TESTLER
- test/widget/urun_test.dart: üç durum, form sınırları, silme onayı.
- test/backend/katalog_test.dart: başka firmanın ürünü değiştirilemez ve silinemez, kurum ürün ekleyemez,
  teklifte kullanılan ürün silinemez ve kategorisi değişmez.
```

Kabul ölçütleri:

- [ ] Örnek firma hesabıyla ürün eklenip düzenlenip silinebiliyor.
- [ ] Yetkisiz silme, sıfır satır döndüğü için "yetkiniz yok" hatası veriyor, sessizce geçmiyor.

## Adım 2: Firmalar ve Firma Detayı

```text
docs/modules/product-catalog.md dosyasındaki E08 ve E09 bölümlerini oku, bu iki ekranı yaz.

- Liste tek istekle gelsin: firma, sehir(ad), urun(kategori(...)). Her kart için ayrı istek atma.
- Arama turkceKucult ile yapılır.
- Firma sorgusunda profil tablosuna ilişki kurma. İletişim ve vergi bilgisi bu ekrana gelmemeli.

TESTLER
- test/widget/firma_test.dart: üç durum, arama ve süzgeçler, 360 dp ve 800 dp genişlikte liste görünümü.
- test/backend/katalog_test.dart içine: firma yanıtında iletişim ve vergi bilgisi yok.
```

Kabul ölçütleri:

- [ ] "IŞIK" araması "Işık Medikal" adını buluyor.
- [ ] Yanıtta e-posta, telefon ve vergi numarası yok.

## Adım 3: Kategoriler ve Ürün Türleri (Faz 7)

```text
docs/modules/product-catalog.md dosyasındaki E28 bölümünü oku, ekranı screens/yonetim/ içine yaz.

- Ekleme ve düzenleme alttan açılan formla. Renk, temadaki altı kategori renginden seçilir.
- Yeni kategoride görsel yoktur. Görseli olmayan kategori ve ürün türü her ekranda renkli zemin üstünde
  simgeyle gösterilir, eksik dosya hatası oluşmaz.
- Pasif yapmadan önce sorulur.

TEST: test/backend/katalog_test.dart içine: yönetici olmayan ekleyemez, pasif kategoriyle ihale açılamaz (G3).
```

Kabul ölçütleri:

- [ ] Yeni eklenen kategori ihale formunda, uygulama yeniden başlatılmadan görünüyor.
- [ ] Pasif kategori eski ihalelerde görünmeye devam ediyor.
