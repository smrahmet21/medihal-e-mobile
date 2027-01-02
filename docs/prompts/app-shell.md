# Prompt: Uygulama İskeleti

| | |
|---|---|
| Faz | 3 |
| Ön koşul | [project-setup](project-setup.md), [database-implementation](database-implementation.md) |
| Dokümanlar | [02](../02-functional-requirements.md), [03](../03-technical-architecture.md), [05](../05-ui-ux-guidelines.md), [06](../06-authentication-authorization.md) |
| Üretilen | `lib/core/` (tema, hatalar, bicim, dogrulama, yetkiler, router), `lib/widgets/`, `test/birim/` |

## Bağlam

1. **Amaç ve kapsam:** Bütün ekranların kullanacağı ortak temel. Modül ekranı yazılmaz.
2. **Veri modelleri:** `Rol`, `IhaleDurumu` enum'ları.
3. **Tablolar:** Yok.
4. **Ekranlar:** Yalnızca gezinme iskeleti. Yazılmamış ekranların yerinde adını gösteren geçici sayfa durur.
5. **İşlemler ve iş kuralları:** Form sınırları G1, G2, G4, G5, G8, G9, G12, G23.
6. **Backend iletişimi:** Yalnızca Supabase hatasının dört türe çevrilmesi.
7. **Yetki:** Adres ve yetki eşleşmesi tek tabloda, `docs/06` "Uygulamadaki kontroller".
8. **Hata ve doğrulama:** `docs/03` "Hata yönetimi".
9. **Diğer modüller:** Hepsi bu parçaları kullanır, kendi benzerini yazmaz.
10. **Test senaryoları:** Adımların içinde.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Biçimleme, doğrulama ve hatalar

**Bitince:** Para, tarih, form sınırları ve hata mesajları tek yerdedir. Ekran henüz yoktur, testler çalışır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/core/bicim.dart` | Yeni | `paraOku`, `paraYaz`, `sayiYaz`, `tarihYaz`, `turkceKucult`, `turkceKarsilastir` |
| `lib/core/dogrulama.dart` | Yeni | Form alanı başına bir kontrol. Hata varsa mesaj, yoksa `null` döner |
| `lib/core/hatalar.dart` | Yeni | `UygulamaHatasi` ve dört türü, `hatayaCevir`, `hatayiCevirerek`, kısıt adından mesaj bulan tablo |
| `test/birim/bicim_test.dart` | Yeni | Kabul edilen ve reddedilen tutarlar, Türkçe harfler |
| `test/birim/dogrulama_test.dart` | Yeni | Her sınırın altı, kendisi ve üstü |
| `test/birim/hatalar_test.dart` | Yeni | Supabase hata kodlarının çevirisi |

### İş sırası

1. `hatalar.dart` içindeki türler. `bicim.dart` geçersiz tutarda `KuralHatasi` fırlattığı için önce gelir.
2. `bicim.dart` ve testi.
3. `dogrulama.dart` ve testi. Mesajları `hatalar.dart` ile aynı fonksiyondan üretir, form ile veritabanı aynı cümleyi kurar.
4. `0001_tablolar.sql` içindeki kısıt adlarını `hatalar.dart` tablosuna işle.

### Verilecek prompt

```text
docs/02, docs/03 "Hata yönetimi" ve docs/05 "Yazım" bölümlerini oku.

lib/core/bicim.dart
- paraOku(String): kuruş (int) döndürür. "48,50", "48.5", "48" kabul. "1.250,00", "48,505", "-5",
  "", "abc" için KuralHatasi. Çeviriyi metin üzerinde yap, double kullanma (K3).
  "1.250" belirsizdir (bin iki yüz elli mi?), üç ondalık sayılır ve reddedilir.
- paraYaz(int kurus): "225.000,00 TL".
- tarihYaz(DateTime): "4 Ocak 2027". sayiYaz(int): "5.000".
- turkceKucult(String): İ -> i, I -> ı, sonra toLowerCase. Veritabanındaki ozel.kucult ile aynı sonucu vermeli.
- turkceKarsilastir(a, b): Türk alfabesine göre sıralama. Veritabanı ı ile i harfini aynı yere koyar.

lib/core/dogrulama.dart
- Her alan için String? döndüren fonksiyonlar: baslik (G1), aciklama (G2), miktar (G9),
  tarihler (G4, G5, G8), birimFiyat (G12), teslimGunu, urunAdi, urunAciklamasi, adSoyad, eposta,
  kurumAdi, firmaAdi, sifre, vergiNo, telefon, soru, yanit, gerekce, iptalNedeni (10-500), askiNedeni (5-300).
- Sınırlar docs/04'teki check kısıtlarıyla aynı olmalı. Mesaj sınırı söyler:
  "Başlık 3 ile 150 karakter arasında olmalı."

lib/core/hatalar.dart
- sealed class UygulamaHatasi: KuralHatasi(mesaj, kural), YetkiHatasi, BaglantiHatasi, BeklenmeyenHata.
- hatayaCevir(Object): PostgrestException kodlarını (P0001, 42501, 23503, 23505, 23514),
  AuthException'ı, zaman aşımı ve bağlantı hatalarını çevirir.
- 23514 ve 23505'te kısıt adından Türkçe mesaj bul, bulunamazsa genel mesaj ver.
  Veritabanının İngilizce mesajını kullanıcıya gösterme.

TESTLER: test/birim/bicim_test.dart, dogrulama_test.dart, hatalar_test.dart
- Her sınırın altı, kendisi ve üstü denenir: 2, 3, 150, 151 gibi.
```

### Kontrol

```
flutter test test/birim
```

| Girdi | Beklenen |
|---|---|
| `paraOku('48,50')` | `4850` |
| `paraOku('1.250')` | `KuralHatasi` |
| `paraYaz(22500000)` | `225.000,00 TL` |
| `turkceKucult('ILIK İĞNE')` | `ılık iğne` |

### Kabul ölçütleri

- [ ] `flutter test test/birim` geçiyor.
- [ ] `bicim.dart` içinde `double` geçmiyor.

## Adım 2: Tema ve ortak parçalar

**Bitince:** Bütün ekranların kullanacağı renkler, form yerleşimi ve üç durum hazırdır.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/core/tema.dart` | Yeni | `Renkler`, `DurumRenkleri`, `uygulamaTemasi()` |
| `lib/models/ihale_durumu.dart` | Yeni | `IhaleDurumu`: yakında, açık, kapalı, iptal |
| `lib/widgets/uc_durum.dart` | Yeni | `UcDurum<T>`: yükleniyor, hata, boş, dolu |
| `lib/widgets/bos_durum.dart` | Yeni | Neden boş olduğu ve sonraki adımın düğmesi |
| `lib/widgets/hata_kutusu.dart` | Yeni | Hata mesajı ve Yeniden dene düğmesi |
| `lib/widgets/etiketler.dart` | Yeni | `DurumEtiketi`, `KategoriEtiketi` |
| `lib/widgets/bilgi_satiri.dart` | Yeni | Etiket ve değer satırı |
| `lib/widgets/onay_penceresi.dart` | Yeni | "Emin misiniz?" penceresi, düğmesinde işlemin adı yazar |
| `lib/widgets/form_sayfasi.dart` | Yeni | Formların ortak yerleşimi ve gönderme davranışı |
| `test/widget/uc_durum_test.dart` | Yeni | Dört durum, yeniden deneme, yenilenirken eski listenin kalması |
| `test/widget/form_sayfasi_test.dart` | Yeni | Kapalı düğme, sunucu hatası, değişmiş formun sorması |
| `test/widget/tema_test.dart` | Yeni | Renkler `docs/05` tablosuyla aynı, düğmeler en az 48 dp |

### İş sırası

1. Tema. Parçalar rengi buradan alır.
2. Küçük parçalar: etiket, bilgi satırı, boş durum, hata kutusu, onay penceresi.
3. `UcDurum`, içinde boş durum ve hata kutusunu kullanır.
4. `FormSayfasi`. En çok iş yapan parçadır, testi de en uzunudur.

### Verilecek prompt

```text
docs/05-ui-ux-guidelines.md dosyasını oku.

lib/core/tema.dart
- Renk tablolarını adlarıyla tanımla. Açık tema, Material 3. Durum renkleri ThemeExtension içinde.
- Dolu düğme vurgu renginde, çerçeveli düğme ana renkte, en az 48 dp yükseklik.

lib/widgets/
- "Ortak parçalar" tablosundaki UcDurum, BosDurum, HataKutusu, DurumEtiketi, KategoriEtiketi,
  BilgiSatiri ve OnayPenceresi parçalarını yaz. IhaleKarti, AralikKarti ve CubukGrafik
  kendi modüllerinde yazılacak.
- UcDurum<T>: AsyncValue<T>, bosMu, bosDurum, yenile ve icerik alır. Yenileme sırasında eski içerik
  ekranda kalır. BaglantiHatasi ve BeklenmeyenHata'da Yeniden dene düğmesi vardır.
- FormSayfasi: kaydırılabilir, en çok 560 dp genişliğinde, üstte sunucu hatası kutusu, altta gönder
  düğmesi olan ortak form yerleşimi. Değiştirilmiş form kapatılırken sorar.
  Gönderme, düğmeyi kapatma ve sunucu hatasını gösterme işi de buradadır, ekranlar yalnızca alanlarını ve
  gönderilecek işlemi verir. Silme gibi ikinci bir işlem onayla çalışan kırmızı düğme olarak eklenebilir.

TESTLER: test/widget/uc_durum_test.dart
- Dört durum, yeniden dene düğmesi, 360 dp genişlik ve 1,3 yazı boyutunda taşma olmaması.
```

### Kontrol

```
flutter test test/widget/uc_durum_test.dart test/widget/form_sayfasi_test.dart test/widget/tema_test.dart
grep -rn "Color(0x" lib --include=*.dart
```

Son komut yalnızca `lib/core/tema.dart` satırlarını göstermelidir.

### Kabul ölçütleri

- [ ] Ekranlarda ve parçalarda doğrudan renk kodu yok, hepsi temadan geliyor.
- [ ] Testler geçiyor.

## Adım 3: Yönlendirme

**Bitince:** 30 adresin hepsi açılır, yazılmamış olanlarda ekranın adı görünür. Her rol kendi dört sekmesini görür.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/core/yetkiler.dart` | Yeni | `Yetki` sabitleri, `adresYetkileri` tablosu, `adresAcikMi` |
| `lib/core/router.dart` | Yeni | `ekranlar` tablosu, `yonlendir`, `routerProvider` |
| `lib/models/rol.dart` | Yeni | `Rol`: yönetici, kurum, firma, denetçi |
| `lib/models/hesap_durumu.dart` | Yeni | `HesapDurumu`: beklemede, onaylı, askıda |
| `lib/models/oturum.dart` | Yeni | `OturumYok`, `OturumBekliyor`, `OturumAcik` |
| `lib/widgets/uygulama_iskeleti.dart` | Yeni | Role göre sekmeler, alt çubuk, `BildirimZili` |
| `lib/screens/gecici_screen.dart` | Geçici | Yazılmamış ekranların yerinde durur. Faz 8'de son ekran yazılınca silinir |
| `lib/uygulama.dart` | Genişler | Tema ve yönlendirici bağlanır |
| `test/birim/router_test.dart` | Yeni | Rol başına açılan ve açılmayan adresler |
| `test/widget/uygulama_test.dart` | Genişler | Sekmeler ve 30 adresin izinli rolde açılması |

### İş sırası

1. Modeller: rol, hesap durumu, oturum.
2. `yetkiler.dart`: adres ve yetki eşleşmesi. Tabloda olmayan adres açılmaz, yeni ekran önce buraya yazılır.
3. `yonlendir` ve testi. Yan etkisiz olduğu için arayüz olmadan denenir.
4. Yönlendirici ve alt çubuk.

| Oturum | İstenen adres | Gidilen |
|---|---|---|
| Yok | `/ihaleler` | `/giris` |
| Onay bekliyor | `/ihaleler` | `/hesap-durumu` |
| Firma | `/yonetim/roller` | `/ana-sayfa` |
| Firma | `/urunlerim` | Değişmez |

### Verilecek prompt

```text
docs/05 "Ekran listesi" ve "Gezinme" ile docs/06 "Yetkiler" ve "Uygulamadaki kontroller" bölümlerini oku.

lib/core/yetkiler.dart
- 15 yetki kodu sabit olarak. Adres kalıbı -> gereken yetki eşleşmesi tek tabloda.

lib/core/router.dart
- E01-E30 adreslerinin tamamı. Sekmeler için StatefulShellRoute, role göre dört sekme.
- String? yonlendir(Oturum oturum, String yol): yan etkisiz fonksiyon.
  Oturum yok -> /giris. Hesap onaysız -> /hesap-durumu. Onaylı kullanıcı /giris'e gelirse -> /ana-sayfa.
  Yetkisi olmayan adres -> /ana-sayfa.
- Oturum sınıfını lib/models/oturum.dart içinde sealed olarak yaz: OturumYok, OturumBekliyor(durum, not),
  OturumAcik(rol, yetkiler, kurulusId). Sağlayıcısı sonraki prompt'ta yazılacak, şimdilik OturumYok döndürsün.
- Yazılmamış ekranlar için adını gösteren GeciciScreen.

lib/widgets/uygulama_iskeleti.dart
- Alt çubuk ve bildirim zili. Zilin sayısı şimdilik 0.

TESTLER: test/birim/router_test.dart
- Dört rol, onaysız hesap ve oturumsuz kullanıcı için izinli ve izinsiz en az ikişer adres.
```

### Kontrol

```
flutter test test/birim/router_test.dart test/widget/uygulama_test.dart
```

Router testleri beklenen adresleri `docs/05`, yetkileri `docs/06` tablosundan okur. Doküman ile kod ayrılırsa test kalır.

### Kabul ölçütleri

- [ ] Router testleri geçiyor.
- [ ] 30 ekranın adresi `docs/05` ile aynı.
