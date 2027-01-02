# Prompt: Kullanıcı Yönetimi

| | |
|---|---|
| Faz | 7 |
| Ön koşul | [authentication](authentication.md) |
| Gereksinim | F03 / G20, G21, G26 |
| Modül | [user-management](../modules/user-management.md) |
| Üretilen | `models/kullanici.dart`, `repositories/kullanici_repository.dart`, `providers/yonetim_provider.dart`, `screens/yonetim/kullanicilar_screen.dart`, `kullanici_detay_screen.dart` |

## Bağlam

1. **Amaç ve kapsam:** Yönetici hesapları inceler, onaylar, reddeder, askıya alır ve askıdan çıkarır. Hesap silme ve yönetici tarafından hesap açma yoktur.
2. **Veri modelleri:** `Kullanici` (id, adSoyad, eposta, telefon, vergiNo, rol, durum, durumNotu, kurulusAdi, sehirAdi, olusturuldu), `HesapDurumu`.
3. **Tablolar:** `profil`, `kurum`, `firma`, `sehir`. Yazma yalnızca `profil.durum` ve `durum_notu`, o da fonksiyonla.
4. **Ekranlar:** E25 Kullanıcılar, E26 Kullanıcı Detayı.
5. **İşlemler ve iş kuralları:** G20, G21. Reddedilen hesap askıda durumuna geçer. Askıya alma nedeni 5-300 karakterdir.
6. **Backend iletişimi:** Liste için `profil` ile `kurum(ad, sehir(ad))` ve `firma(ad, sehir(ad))`. Değişiklik için `rpc('hesap_durumu_degistir')`.
7. **Yetki:** `kullanici.yonet`. Diğer roller `profil` tablosunda yalnızca kendini görür.
8. **Hata ve doğrulama:** Yönetici kendi hesabını değiştiremez, ekranda da düğme yoktur.
9. **Diğer modüller:** E03 nedeni gösterir, bildirim ve işlem kaydı veritabanında oluşur, ana sayfa bekleyen sayısını kullanır.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Liste

**Bitince:** Yönetici bütün hesapları durumuna göre görür, arar ve role göre süzer.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/kullanici.dart` | Yeni | `Kullanici`, arama ve rol süzgeci |
| `lib/repositories/kullanici_repository.dart` | Yeni | `kullanicilar(durum, atla:)`, `sayisi(durum)` |
| `lib/providers/sayfali_liste.dart` | Yeni | `SayfaliNotifier`: uzun listelerin ortak davranışı. İhaleler listesi de buna geçer |
| `lib/providers/yonetim_provider.dart` | Yeni | `kullanicilarProvider`, `bekleyenHesapProvider` |
| `lib/providers/ihale_provider.dart` | Genişler | İhale listesi ortak sınıfı kullanır |
| `lib/widgets/devam_gostergesi.dart` | Yeni | Liste sonuna gelince sonraki sayfayı ister |
| `lib/screens/yonetim/kullanicilar_screen.dart` | Yeni | E25 |
| `lib/screens/ihale/ihaleler_screen.dart` | Genişler | Ortak devam göstergesini kullanır |
| `lib/core/router.dart` | Genişler | E25 |
| `test/birim/yonetim_test.dart` | Yeni | `fromJson`, arama |
| `test/widget/kullanici_test.dart` | Yeni | Sekmeler, arama, uzun liste |
| `test/backend/kullanici_test.dart` | Yeni | Sıra, sayfalar, diğer rollerin yalnızca kendini görmesi |

### İş sırası

1. Model. Denetçinin kuruluşu olmadığı için `kurulusAdi` boş olabilir.
2. Repository: hesap, kurum veya firma adı ve şehir tek istekte.
3. Sayfalı listeyi ortak sınıfa taşı. İkinci kez yazılan kod burada birleştirilir.
4. Ekran ve sekmeler.
5. Arama henüz yüklenmemiş sayfalardaki hesabı da bulmalıdır.

### Verilecek prompt

```text
docs/modules/user-management.md dosyasını oku. E25 ekranını yaz.

- Sekmeler: Onay bekleyen (sayısıyla), Onaylı, Askıda. Arama ad, kuruluş ve e-postada, turkceKucult ile.
- Onay bekleyenler eskiden yeniye, diğerleri ada göre.
- Kuruluş adı kurum veya firma ilişkisinden gelir, ikisi de yoksa boş kalır. Denetçi satırı bozulmamalı.
- 30'ar yüklenir.

TEST: üç sekme, üç durum, denetçi satırı.
```

### Kontrol

```
flutter test test/birim/yonetim_test.dart test/widget/kullanici_test.dart test/widget/ihale_test.dart
flutter test test/backend/kullanici_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

İhale testleri de çalıştırılır, çünkü o listenin sayfalama kodu taşındı.

### Kabul ölçütleri

- [ ] Yönetici bütün hesapları görüyor, kurum hesabıyla `/yonetim/kullanicilar` adresi Ana Sayfa'ya dönüyor.

## Adım 2: Detay ve durum değiştirme

**Bitince:** Yönetici hesabı onaylar, reddeder, askıya alır ve askıdan çıkarır. Hesabın sahibi nedenini görür.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/repositories/kullanici_repository.dart` | Genişler | `kullanici(id)`, `durumDegistir` |
| `lib/providers/yonetim_provider.dart` | Genişler | `kullaniciProvider`: detay ve durum değiştirme |
| `lib/widgets/etiketler.dart` | Genişler | `HesapEtiketi` |
| `lib/widgets/alt_islemler.dart` | Genişler | Düğmenin yerine veya altına açıklama |
| `lib/screens/yonetim/kullanici_detay_screen.dart` | Yeni | E26 |
| `lib/core/router.dart` | Genişler | E26 |
| `test/widget/kullanici_test.dart` | Genişler | Duruma göre düğmeler, kendi hesabı |
| `test/backend/kullanici_test.dart` | Genişler | Durum geçişleri, bildirim ve kayıt |
| `test/backend/hesap_test.dart` | Aynı kalır | Onaydan önce ve sonra ihale açma Faz 2'de yazıldı, burada yeniden çalıştırılır |

Hesabın durumları:

```mermaid
stateDiagram-v2
    [*] --> Beklemede: Kayıt
    Beklemede --> Onaylı: Onayla
    Beklemede --> Askıda: Reddet, nedeniyle
    Onaylı --> Askıda: Askıya al, nedeniyle
    Askıda --> Onaylı: Askıdan çıkar
```

Hiçbir hesap yeniden beklemeye dönmez ve silinmez.

### İş sırası

1. Detay sorgusu ve ekranın bilgi bölümü.
2. Duruma göre düğmeler, kendi hesabında açıklama.
3. Onay ve neden pencereleri.
4. İşlemden sonra listelerin yenilenmesi. İşlem sürerken sayfadan çıkılsa da yenilenmelidir.
5. Backend testleri.

### Verilecek prompt

```text
docs/modules/user-management.md dosyasındaki E26 bölümünü oku, ekranı yaz.

- Duruma göre düğmeleri göster. Kendi hesabında düğme yerine açıklama yazar.
- Onayla: OnayPenceresi kuruluş adını ve vergi numarasını gösterir, yönetici son kez kontrol eder.
- Reddet ve Askıya al: neden ister.
- İşlem bitince detay, liste ve bekleyen sayısı yenilenir.
- Yönetici ataması düğmesi için yer bırak, role-management prompt'unda yazılacak.

TEST: test/backend/hesap_test.dart içine: beklemedeki kurum ihale açamaz, onaylanınca açar; askıya alınan
kullanıcı aynı oturumla veri göremez; yönetici kendini askıya alamaz; diğer üç rol fonksiyonu çağıramaz.
```

### Kontrol

```
flutter test test/widget/kullanici_test.dart
flutter test test/backend/kullanici_test.dart test/backend/hesap_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Emülatörde: yeni kurum kaydı aç, `yonetici` ile vergi numarasını görüp onayla, kurum hesabında Yenile'ye bas. Ana Sayfa açılmalıdır. Sonra aynı hesap askıya alınır ve neden E03'te okunur.

### Kabul ölçütleri

- [ ] Yeni kayıt olan kurum, yönetici onayından sonra Yenile'ye basınca uygulamaya giriyor.
- [ ] Askıya alınan hesap yöneticinin yazdığı nedeni görüyor.
- [ ] Testler geçiyor.
