# 5. Ekranlar ve Arayüz Kuralları

## Ekran listesi

30 ekran vardır. Ayrıntılı davranışları ilgili modül dokümanındadır.

| No | Ekran | Adres | Kim görür? | Modül |
|---|---|---|---|---|
| E01 | Giriş | `/giris` | Giriş yapmamış | [06](06-authentication-authorization.md) |
| E02 | Kayıt | `/kayit` | Giriş yapmamış | [06](06-authentication-authorization.md) |
| E03 | Hesap Durumu | `/hesap-durumu` | Beklemede veya askıda | [06](06-authentication-authorization.md) |
| E04 | Ana Sayfa | `/ana-sayfa` | Herkes, role göre içerik | [dashboard](modules/dashboard.md) |
| E05 | İhaleler | `/ihaleler` | Herkes | [tender](modules/tender.md) |
| E06 | İhale Detayı | `/ihaleler/:id` | Herkes, role göre düğmeler | [tender](modules/tender.md) |
| E07 | İhale Soruları | `/ihaleler/:id/sorular` | Herkes | [tender-questions](modules/tender-questions.md) |
| E08 | Firmalar | `/firmalar` | Herkes | [product-catalog](modules/product-catalog.md) |
| E09 | Firma Detayı | `/firmalar/:id` | Herkes | [product-catalog](modules/product-catalog.md) |
| E10 | Bildirimler | `/bildirimler` | Herkes | [notification](modules/notification.md) |
| E11 | Profil | `/profil` | Herkes | [profile-settings](modules/profile-settings.md) |
| E12 | Profil Düzenle | `/profil/duzenle` | Herkes | [profile-settings](modules/profile-settings.md) |
| E13 | Ayarlar | `/ayarlar` | Herkes | [profile-settings](modules/profile-settings.md) |
| E14 | Şifre Değiştir | `/ayarlar/sifre` | Herkes | [profile-settings](modules/profile-settings.md) |
| E15 | İhalelerim | `/ihalelerim` | Kurum | [tender](modules/tender.md) |
| E16 | İhale Formu | `/ihalelerim/yeni`, `/ihalelerim/:id/duzenle` | Kurum | [tender](modules/tender.md) |
| E17 | Gelen Teklifler | `/ihaleler/:id/teklifler` | Kurum, denetçi | [bid](modules/bid.md) |
| E18 | Kazanan Seçimi | `/ihaleler/:id/kazanan` | Kurum | [bid](modules/bid.md) |
| E19 | Ürünlerim | `/urunlerim` | Firma | [product-catalog](modules/product-catalog.md) |
| E20 | Ürün Formu | `/urunlerim/yeni`, `/urunlerim/:id` | Firma | [product-catalog](modules/product-catalog.md) |
| E21 | Teklif Formu | `/ihaleler/:id/teklif` | Firma | [bid](modules/bid.md) |
| E22 | Tekliflerim | `/tekliflerim` | Firma | [bid](modules/bid.md) |
| E23 | Teklif Detayı | `/teklifler/:id` | Teklifin sahibi, kapanınca kurum ve denetçi | [bid](modules/bid.md) |
| E24 | Takip Ettiklerim | `/takip` | Firma | [tender](modules/tender.md) |
| E25 | Kullanıcılar | `/yonetim/kullanicilar` | Yönetici | [user-management](modules/user-management.md) |
| E26 | Kullanıcı Detayı | `/yonetim/kullanicilar/:id` | Yönetici | [user-management](modules/user-management.md) |
| E27 | Roller ve Yetkiler | `/yonetim/roller` | Yönetici | [role-management](modules/role-management.md) |
| E28 | Kategoriler ve Ürün Türleri | `/yonetim/kategoriler` | Yönetici | [product-catalog](modules/product-catalog.md) |
| E29 | İşlem Kayıtları | `/denetim/kayitlar` | Yönetici, denetçi | [reporting](modules/reporting.md) |
| E30 | Raporlar | `/raporlar` | Yönetici, denetçi | [reporting](modules/reporting.md) |

## Gezinme

Alt çubukta her rol için dört sekme vardır. Bildirim zili ve okunmamış sayısı, sekme ekranlarının üst çubuğundadır.

| Rol | 1. sekme | 2. sekme | 3. sekme | 4. sekme |
|---|---|---|---|---|
| Kurum | Ana Sayfa | İhaleler | İhalelerim | Profil |
| Firma | Ana Sayfa | İhaleler | Tekliflerim | Profil |
| Yönetici | Ana Sayfa | İhaleler | Kullanıcılar | Profil |
| Denetçi | Ana Sayfa | İhaleler | Raporlar | Profil |

Diğer ekranlara Ana Sayfa'daki kısayollardan, Profil menüsünden veya ilgili kaydın içinden gidilir. Ana Sayfa'daki kart, sekme ekranını adresin sonundaki süzgeçle açar: `/ihalelerim?sekme=kapali`. Tanınmayan süzgeç yok sayılır.

```mermaid
flowchart TD
    A[Uygulama açılır] --> B{Oturum var mı?}
    B -- Hayır --> E01[Giriş]
    E01 --> E02[Kayıt]
    E02 --> E03[Hesap Durumu]
    B -- Evet --> C{Hesap onaylı mı?}
    C -- Hayır --> E03
    C -- Evet --> E04[Ana Sayfa]
    E04 --> E05[İhaleler]
    E05 --> E06[İhale Detayı]
    E06 -- Firma --> E21[Teklif Formu]
    E06 -- Kurum, kapanınca --> E17[Gelen Teklifler]
    E17 --> E18[Kazanan Seçimi]
    E06 --> E07[Sorular]
    E04 --> E10[Bildirimler]
    E10 --> E06
```

## Renkler

Web sürümüyle aynıdır. `core/tema.dart` içinde tanımlanır, ekranda doğrudan renk kodu yazılmaz.

| Ad | Kod | Kullanım |
|---|---|---|
| koyu | `#0B4A4F` | Üst çubuk |
| ana | `#0F6B70` | Seçili sekme, bağlantı, ikincil düğme |
| vurgu | `#D8432B` | Ekrandaki tek ana düğme, okunmamış sayısı |
| zemin | `#F3F8F8` | Ekran arka planı |
| açık | `#E4F2F1` | Bilgi kutusu, teklif aralığı kutusu |
| yazı | `#142528` | Ana metin |
| soluk | `#4C6063` | Yardımcı metin |
| çizgi | `#C9D8D8` | Kart kenarı |

| Durum etiketi | Zemin | Yazı |
|---|---|---|
| Açık | `#D6F0DC` | `#125427` |
| Yakında | `#FDEAC4` | `#6B4300` |
| Kapalı | `#E4E7E8` | `#3F4B4D` |
| İptal | `#FDE4DF` | `#8A1F0D` |

Durum yalnızca renkle değil, yazıyla da belirtilir. Uygulama açık temalıdır, koyu tema yoktur.

## Uygulama simgesi

Giriş ekranındaki sağlık çantası: "koyu" renkte zemin üstünde beyaz. Artı işareti zemin rengindedir. Beyaz üstüne kırmızı artı kullanılmaz, Kızılhaç amblemine benzer ve o amblem korumalıdır. Dosyaları `android/app/src/main/res/` içindedir: Android 8 ve üstü için çizim, eskileri için PNG.

## Ortak parçalar (`lib/widgets/`)

| Parça | Görevi |
|---|---|
| `UygulamaIskeleti` | Alt çubuk, bildirim zili |
| `UcDurum` | `AsyncValue` alır; yükleniyor, hata ve boş durumlarını gösterir, doluysa içeriği çizer |
| `BosDurum` | Kısa açıklama ve varsa sonraki adımın düğmesi |
| `HataKutusu` | Hata mesajı ve Yeniden dene düğmesi |
| `FormSayfasi` | Bütün formların yerleşimi ve gönderme davranışı. Aşağıdaki "Formlar" kurallarını uygular. Silme gibi ikinci bir işlemi olabilir. Kısa formlar `formuAlttanAc` ile alttan açılır |
| `SifreAlani` | Göster/gizle düğmesi olan şifre alanı |
| `SehirAlani` | Veritabanından gelen şehir listesi |
| `TarihAlani` | Dokununca takvim açan alan. İzin verilmeyen günler seçilemez |
| `KartListesi` | Başlıklı gruplar halinde kartlar. Geniş ekranda iki sütun olur, aşağı çekince yenilenir |
| `DevamGostergesi` | Sayfa sayfa yüklenen listenin sonundaki gösterge. Görününce sonraki sayfayı ister, hata olursa Yeniden dene düğmesi gösterir |
| `AramaKutusu`, `SuzgecAlani` | Listelerin üstündeki arama ve seçim kutuları |
| `UrunKarti` | Ürünün adı ve açıklaması. Kartlar kategori başlığı altında toplanır |
| `IhaleKarti` | Görsel, başlık, kurum, ürün ve miktar, durum, kalan gün |
| `TeklifKarti` | Başlık, birim fiyat, toplam ve etiketler. Tekliflerim ve Gelen Teklifler kullanır |
| `UrunGorseli` | Ürün türünün veya kategorinin fotoğrafı. Yoksa simge gösterir |
| `DurumEtiketi`, `KategoriEtiketi`, `UyariEtiketi`, `SonucEtiketi`, `KazananEtiketi`, `HesapEtiketi`, `BilgiEtiketi` | Renkli küçük etiket |
| `BolumKarti` | Detay sayfalarındaki başlıklı kutu |
| `BilgiSatiri` | Etiket ve değer |
| `AltIslemler` | Detay sayfasının altında sabit duran düğmeler ve varsa açıklaması |
| `SecimAlani` | Formda seçeneklerden birini işaretleten alan |
| `AralikKarti` | Alt, orta, üst fiyat |
| `OnayPenceresi` | Geri alınamayan işlemlerden önce sorar |
| `NedenPenceresi` | Geri alınamayan işlemi, yazılan nedenle birlikte gönderir. Hata olursa yazılan kalır |
| `TehlikeliDugme` | Silme ve iptal gibi işlemlerin kırmızı çerçeveli düğmesi |
| `SayiKarti`, `SayiIzgarasi` | Büyük sayı ve başlığı. Telefonda ikişer, 600 dp ve üstünde dörder dizilir |
| `CubukGrafik` | Raporlardaki yatay çubuklar. Değer her zaman yazıyla da görünür |

## Üç durum

| Durum | Nasıl görünür? |
|---|---|
| Yükleniyor | Ortada gösterge. Liste yenilenirken eski liste ekranda kalır |
| Hata | Hata türüne göre mesaj ve Yeniden dene düğmesi |
| Boş | Neden boş olduğu ve ne yapılabileceği, örneğin "Henüz ürün eklemediniz. Teklif vermek için en az bir ürün ekleyin." |

## Formlar

- Etiket alanın üstünde yazar, sınır varsa altında yardımcı metin olarak durur.
- Hata, ilgili alanın altında ve gönderince görünür. Kullanıcı yazdıkça silinir.
- Sunucudan gelen kural mesajı formun üstündeki kutuda görünür, yazılanlar silinmez.
- Gönderirken düğme kapanır ve gösterge döner. Böylece iki kez gönderilmez.
- Para alanı sayı klavyesi açar, `48,50` kabul eder, binlik ayırıcı kabul etmez.
- Değiştirilmiş form kapatılırken sorulur.
- Silme, geri çekme, kazanan seçme, hesap onayı, yetki kaldırma ve pasif yapma `OnayPenceresi`; ihale iptali, hesap reddi ve askıya alma `NedenPenceresi` ister.

## Yazım

- Tarih `4 Ocak 2027`, para `225.000,00 TL`, miktar `5.000 çift` biçimindedir.
- Düğmede ne olacağı yazar: "Teklifi gönder", "İhaleyi iptal et". "Tamam" yazılmaz.
- Mesajlar kısa ve suçlamayan cümlelerdir.

## Ekran boyutları

- En dar hedef 360 dp. Hiçbir metin taşmaz, uzun başlık en çok iki satır olur.
- Liste sonuna kadar kaydırılınca son satır telefonun gezinme çubuğunun üstünde kalır.
- 600 dp ve üstünde listeler iki sütun, formlar ortada en çok 560 dp genişliğindedir.
- Telefonun yazı boyutu büyütüldüğünde (1,3 kat) ekranlar kaydırılabilir ve düğmeler görünür kalır.
- Dokunma alanı en az 48 × 48 dp'dir.
- Yalnızca simge olan düğmelere `tooltip` yazılır, ekran okuyucu bunu okur.
