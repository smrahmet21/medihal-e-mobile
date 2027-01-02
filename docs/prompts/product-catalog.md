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

**Bitince:** Firma ürünlerini ekler, düzenler ve siler. Teklifte kullanılmış ürünü silemez.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/kategori.dart` | Yeni | `Kategori` |
| `lib/models/urun_turu.dart` | Yeni | `UrunTuru` |
| `lib/models/urun.dart` | Yeni | `Urun`, kategorinin kendisini taşır |
| `lib/repositories/urun_repository.dart` | Yeni | `firmaninUrunleri`, `ekle`, `guncelle`, `sil` |
| `lib/repositories/katalog_repository.dart` | Genişler | `kategoriler()`, `urunTurleri()` |
| `lib/providers/urun_provider.dart` | Yeni | `urunlerimProvider`: liste, `kaydet`, `sil` |
| `lib/providers/katalog_provider.dart` | Genişler | `kategorilerProvider`, `urunTurleriProvider` |
| `lib/providers/oturum_provider.dart` | Genişler | `kurulusIdProvider`: giriş yapan firmanın kimliği |
| `lib/models/oturum.dart` | Genişler | `OturumAcik` kuruluşun kimliğini de taşır |
| `lib/widgets/kart_listesi.dart` | Yeni | Başlıklı kart grupları, geniş ekranda iki sütun, aşağı çekince yenileme |
| `lib/widgets/urun_karti.dart` | Yeni | Ürünün adı ve açıklaması |
| `lib/widgets/form_sayfasi.dart` | Genişler | Onay isteyen ikinci işlem, burada Sil |
| `lib/core/tema.dart` | Genişler | Sağ alttaki ekleme düğmesinin rengi |
| `lib/screens/firma/urunlerim_screen.dart` | Yeni | E19 |
| `lib/screens/firma/urun_formu_screen.dart` | Yeni | E20, ekleme ve düzenleme aynı ekran |
| `lib/core/router.dart` | Genişler | E19 ve E20 gerçek ekranlara bağlanır |
| `test/widget/urun_test.dart` | Yeni | İki ekranın davranışı |
| `test/backend/katalog_test.dart` | Yeni | Sahiplik ve silme kuralları |

### İş sırası

1. Modeller ve `fromJson`.
2. Repository. Güncelleme ve silmede dönen satır boşsa `YetkiHatasi`.
3. Sağlayıcı. Yazma işlemi buradan geçer ve listeyi yeniler.
4. Ortak parçalar, sonra iki ekran, en son adresler.
5. Widget testleri, ardından backend testleri.

Bu sıra sonraki bütün modüllerde aynıdır: model, repository, sağlayıcı, parça, ekran, adres, test. İlk modül bitince kod baştan sona okunur, beğenilmeyen bir şey varsa [common-rules](common-rules.md) dosyasına yazılır.

### Verilecek prompt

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

### Kontrol

```
flutter test test/widget/urun_test.dart
flutter test test/backend/katalog_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Emülatörde `firma1` hesabıyla: yeni ürün ekle, adını değiştir, sil. Sonra teklifte kullanılmış bir ürünü silmeyi dene, "Bu ürünle verilmiş teklif var, silinemez." yazmalıdır.

### Kabul ölçütleri

- [ ] Örnek firma hesabıyla ürün eklenip düzenlenip silinebiliyor.
- [ ] Yetkisiz silme, sıfır satır döndüğü için "yetkiniz yok" hatası veriyor, sessizce geçmiyor.

## Adım 2: Firmalar ve Firma Detayı

**Bitince:** Her rol firmaları arar, süzer ve ürünlerine bakar. İletişim ve vergi bilgisi hiçbir yerde görünmez.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/firma.dart` | Yeni | `Firma`, `FirmaDetayi`, ada, kategoriye ve şehre göre süzme |
| `lib/repositories/firma_repository.dart` | Yeni | `firmalar()`, `detay(id)` |
| `lib/providers/firma_provider.dart` | Yeni | `firmalarProvider`, `firmaDetayiProvider` |
| `lib/widgets/arama_kutusu.dart` | Yeni | Listelerin üstündeki arama alanı |
| `lib/widgets/suzgec_alani.dart` | Yeni | Seçim kutusu, ilk seçenek süzgeci kaldırır |
| `lib/screens/firma/firmalar_screen.dart` | Yeni | E08 |
| `lib/screens/firma/firma_detay_screen.dart` | Yeni | E09 |
| `lib/core/router.dart` | Genişler | E08 ve E09 |
| `test/widget/firma_test.dart` | Yeni | Arama, süzgeçler, iki ekranın durumları |
| `test/widget/kart_listesi_test.dart` | Yeni | Dar ekranda bir, geniş ekranda iki sütun |
| `test/backend/katalog_test.dart` | Genişler | Yanıtta iletişim bilgisi olmaması |

### İş sırası

1. Model ve süzme fonksiyonu. Süzme arayüzden ayrıdır, kendi başına denenir.
2. Repository: firma, şehir ve ürün kategorileri tek istekte.
3. Arama kutusu ve süzgeç alanı. İhaleler ve Kullanıcılar ekranı da bunları kullanacak.
4. Liste, sonra detay ekranı.

### Verilecek prompt

```text
docs/modules/product-catalog.md dosyasındaki E08 ve E09 bölümlerini oku, bu iki ekranı yaz.

- Liste tek istekle gelsin: firma, sehir(ad), urun(kategori(...)). Her kart için ayrı istek atma.
- Arama turkceKucult ile yapılır.
- Firma sorgusunda profil tablosuna ilişki kurma. İletişim ve vergi bilgisi bu ekrana gelmemeli.

TESTLER
- test/widget/firma_test.dart: üç durum, arama ve süzgeçler, 360 dp ve 800 dp genişlikte liste görünümü.
- test/backend/katalog_test.dart içine: firma yanıtında iletişim ve vergi bilgisi yok.
```

### Kontrol

```
flutter test test/widget/firma_test.dart test/widget/kart_listesi_test.dart
flutter test test/backend/katalog_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Emülatörde: ada göre ara, kategori süzgeci seç, "Süzgeçleri temizle" ile listeye dön. Firma Detayı'nda telefon, e-posta ve vergi numarası görünmemelidir.

### Kabul ölçütleri

- [ ] "IŞIK" araması "Işık Medikal" adını buluyor.
- [ ] Yanıtta e-posta, telefon ve vergi numarası yok.

## Adım 3: Kategoriler ve Ürün Türleri (Faz 7)

**Bitince:** Yönetici kategori ve ürün türü ekler, düzenler, pasif yapar. Değişiklik ihale formuna hemen yansır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/screens/yonetim/kategoriler_screen.dart` | Yeni | E28 ve alttan açılan iki form |
| `lib/repositories/katalog_repository.dart` | Genişler | `kategoriKaydet`, `kategoriAktifligi`, `urunTuruKaydet`, `urunTuruAktifligi` |
| `lib/models/urun_turu.dart` | Genişler | Seçilebilen birimler: adet, çift, kutu, şişe |
| `lib/providers/katalog_provider.dart` | Genişler | Kaydetme ve aktiflik değişimi, ilgili listelerin yenilenmesi |
| `lib/core/tema.dart` | Genişler | Seçilebilen altı kategori rengi |
| `lib/core/dogrulama.dart` | Genişler | `kategoriAdi`, `urunTuruAdi` |
| `lib/core/hatalar.dart` | Genişler | "Bu adda bir kategori zaten var." gibi iki mesaj |
| `lib/widgets/form_sayfasi.dart` | Genişler | `formuAlttanAc`: kısa formların alttan açılması |
| `lib/core/router.dart` | Genişler | E28 |
| `test/widget/kategori_test.dart` | Yeni | Liste ve iki form |
| `test/backend/katalog_test.dart` | Genişler | Yönetici dışındakiler yazamaz, pasif kategoriyle ihale açılamaz |

### İş sırası

1. Sınırlar ve hata mesajları.
2. Repository ve sağlayıcıdaki yazma işlemleri.
3. Alttan açılan form yerleşimi, sonra iki form.
4. Liste ekranı, adres, testler.

### Verilecek prompt

```text
docs/modules/product-catalog.md dosyasındaki E28 bölümünü oku, ekranı screens/yonetim/ içine yaz.

- Ekleme ve düzenleme alttan açılan formla. Renk, temadaki altı kategori renginden seçilir.
- Yeni kategoride görsel yoktur. Görseli olmayan kategori ve ürün türü her ekranda renkli zemin üstünde
  simgeyle gösterilir, eksik dosya hatası oluşmaz.
- Pasif yapmadan önce sorulur.

TEST: test/backend/katalog_test.dart içine: yönetici olmayan ekleyemez, pasif kategoriyle ihale açılamaz (G3).
```

### Kontrol

```
flutter test test/widget/kategori_test.dart
flutter test test/backend/katalog_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

İki hesapla denenir: yönetici yeni kategori ve ürün türü ekler, kurum İhale aç formunda bunları görür. Yönetici pasif yapınca formdan kalkar, eski ihalelerde kalır.

### Kabul ölçütleri

- [ ] Yeni eklenen kategori ihale formunda, uygulama yeniden başlatılmadan görünüyor.
- [ ] Pasif kategori eski ihalelerde görünmeye devam ediyor.
