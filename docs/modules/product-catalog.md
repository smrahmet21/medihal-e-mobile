# Modül: Ürün, Firma ve Kategori

Prompt: [prompts/product-catalog.md](../prompts/product-catalog.md) | İşlevler: F06, F07, F08 | Ekranlar: E08, E09, E19, E20, E28

## Amaç ve kapsam

Firma sattığı ürünleri ekler. Herkes firmaları ve ürünlerini inceler. Yönetici kategori ve ürün türlerini yönetir. Firmanın hangi ihaleden haberdar olacağını ve teklif verip veremeyeceğini ürünlerinin kategorisi belirler.

## Veri

Tablolar: `kategori`, `urun_turu`, `urun`, `firma`, `sehir`.

| Model | Alanlar |
|---|---|
| `Kategori` | id, ad, renk, gorsel, aktif |
| `UrunTuru` | id, kategoriId, ad, birim, gorsel, aktif |
| `Urun` | id, firmaId, kategori, ad, aciklama |
| `Firma` | id, ad, sehirId, sehirAdi, tanitim, kategoriler, urunSayisi |
| `Sehir` | id, ad |

Ürün ve firma, kategorinin kendisini taşır. Etiketin adı ve rengi böylece tek istekle gelir.

`urun_turu` ihalede istenebilecek ürünlerin sabit listesidir. `urun` ise firmanın kendi yazdığı üründür, örneğin "Pudrasız cerrahi eldiven".

## Ekranlar

### E19 Ürünlerim

- Firmanın ürünleri kategoriye göre gruplanır. Dokununca E20 açılır, sağ altta Ürün ekle.
- Boş durum: "Henüz ürün eklemediniz. Teklif vermek için en az bir ürün ekleyin."

### E20 Ürün Formu

- Alanlar: kategori, ad, açıklama. Düzenlemede Sil düğmesi de vardır.
- Teklifte kullanılmış ürünün kategorisi değiştirilemez ve ürün silinemez: "Bu ürünle verilmiş teklif var."

### E08 Firmalar

- Ada göre arama, kategori ve şehir süzgeci. Kartta ad, şehir, kategori etiketleri, ürün sayısı.
- Süzgeçlerde yalnızca en az bir firması olan kategori ve şehirler çıkar.
- Sonuç yoksa süzgeçler tek düğmeyle temizlenir.

### E09 Firma Detayı

- Ad, şehir, tanıtım ve ürünler. Telefon, e-posta ve vergi numarası gösterilmez.

### E28 Kategoriler ve Ürün Türleri

- Kategoriler açılır liste halindedir, içinde ürün türleri ve birimleri yazar.
- Ekleme ve düzenleme alttan açılan formla yapılır. Silme yoktur, düzenleme formunda Pasif yap vardır. Pasif yaparken sorulur, Aktif yap sormaz.
- Renk, temadaki altı kategori renginden seçilir: Turkuaz, Mavi, Mor, Yeşil, Kahverengi, Pembe.
- Ürün türünün birimi değişirse eski ihalelerin miktarı da yeni birimle yazılır, çünkü birim ihalede değil ürün türünde durur. Form bunu alanın altında söyler.
- Pasif kategori yeni ihale ve ürün formunda çıkmaz, eski kayıtlarda görünmeye devam eder.

## İş kuralları

G3, G9, G10 ([02](../02-functional-requirements.md)). Ayrıca:

- Kategori adı 2-40, ürün türü adı 2-60 karakterdir.
- Ürün adı 2-120, açıklaması 1-500 karakterdir.
- Teklifte kullanılmış ürünün kategorisi değişmez. Değişseydi kurum başka alandan bir ürünle verilmiş teklif görürdü. Bunu veritabanında bir tetikleyici engeller.
- Firmalar listesinde yalnızca hesabı onaylı firmalar bulunur, onaysız firmanın adresi açılınca "Bu firma bulunamadı." yazar (G20).

## Backend

| İşlem | Çağrı |
|---|---|
| Kategori, ürün türü, şehir | Tablodan okunur, uygulama açıkken bellekte tutulur |
| Ürün ekleme, düzenleme, silme | `urun` tablosu, `.select()` ile sonucu kontrol edilir |
| Firma listesi | `firma` ile `sehir` ve `urun(kategori(...))` ilişkisi, tek istek |
| Kategori yazma | `kategori`, `urun_turu` tabloları |

## Yetki

Ürün yazma `urun.yaz` ve sahiplik, firma okuma `firma.oku`, kategori yazma `kategori.yonet`.

## Hata ve doğrulama

- Silinemeyen ürün `23503` hatası döner, "Bu ürünle verilmiş teklif var, silinemez." mesajına çevrilir.
- Aynı adlı kategori `23505` hatası döner: "Bu adda bir kategori zaten var." Ürün türünde mesaj "Bu kategoride bu adda bir ürün türü zaten var." olur.

## Diğer modüllerle ilişki

İhale formu kategori ve ürün türünü ([tender](tender.md)), teklif formu firmanın ürünlerini ([bid](bid.md)), yeni ihale bildirimi ürün kategorilerini ([notification](notification.md)) kullanır.

## Test senaryoları

- Ürün adı 1 ve 121 karakterde, açıklama boşken ve 501 karakterde reddedilir.
- Firma başka firmanın ürününü değiştiremez ve silemez. Kurum ürün ekleyemez.
- Teklifte kullanılan ürün silinemez, kategorisi değişmez.
- Yönetici olmayan kategori ekleyemez. Pasif kategoriyle ihale açılamaz.
- E09 ekranında ve yanıtında iletişim bilgisi yoktur.
