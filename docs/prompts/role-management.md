# Prompt: Rol ve Yetki Yönetimi

| | |
|---|---|
| Faz | 7 |
| Ön koşul | [user-management](user-management.md) |
| Gereksinim | F18 / G21, G22, G25 |
| Modül | [role-management](../modules/role-management.md) |
| Üretilen | `models/yetki.dart`, `repositories/rol_repository.dart`, `screens/yonetim/roller_screen.dart`, E26'ya yönetici ataması |

## Bağlam

1. **Amaç ve kapsam:** Rol yetkilerini veritabanından yönetmek ve denetçiyi yönetici yapmak. Yeni rol eklenmez.
2. **Veri modelleri:** `Rol`, `Yetki` (kod, ad, modul), `RolYetkileri`.
3. **Tablolar:** `rol`, `yetki`, `rol_yetki`, `profil.rol_kodu`.
4. **Ekranlar:** E27, E26 içindeki atama düğmesi.
5. **İşlemler ve iş kuralları:** G21, G22, G25. Yetki ve rol eşleşmeleri modül dokümanındaki tabloda.
6. **Backend iletişimi:** `rpc('rol_yetkisi_degistir')`, `rpc('rol_degistir')`.
7. **Yetki:** `rol.yonet`.
8. **Hata ve doğrulama:** Kilitli yetki ve uygunsuz eşleşme sunucuda reddedilir. Başarısız işlemde düğme eski haline döner.
9. **Diğer modüller:** Bütün ekranlar `yetkilerProvider` üzerinden etkilenir.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Roller ve Yetkiler ekranı

**Bitince:** Yönetici bir rolün yetkisini uygulamadan açar ve kapatır. Ekranlar ve veritabanı birlikte uyar.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/yetki.dart` | Yeni | `YetkiTanimi`, `RolYetkileri`, `kilitliMi` |
| `lib/repositories/rol_repository.dart` | Yeni | `yetkiler()`, `rolYetkileri()`, `yetkiDegistir` |
| `lib/providers/yonetim_provider.dart` | Genişler | `rollerProvider`: okuma ve değiştirme |
| `lib/screens/yonetim/roller_screen.dart` | Yeni | E27 |
| `lib/core/router.dart` | Genişler | E27 |
| `test/birim/yonetim_test.dart` | Genişler | Yetki ve rol eşleşmesi, modül dokümanındaki tabloyla karşılaştırılır |
| `test/widget/roller_test.dart` | Yeni | Gruplama, kilitli yetki, onay, geri dönme |

Bir yetki kapatılınca olanlar:

```mermaid
flowchart LR
    A[Yönetici yetkiyi kapatır] --> B[rol_yetkisi_degistir]
    B --> C[rol_yetki satırı silinir]
    C --> D[Veritabanı hemen uygular]
    C --> E[Açık uygulama ön plana gelince sekme ve düğme kaybolur]
```

### İş sırası

1. Model ve eşleşme kuralı, birim testiyle.
2. Repository ve sağlayıcı.
3. Ekran: rol seçimi, gruplar, anahtarlar.
4. Kapatma onayı, kilitli yetkinin açıklaması.
5. Yönetici kendi rolünü değiştirdiyse oturumu yenile.

### Verilecek prompt

```text
docs/modules/role-management.md dosyasını oku. E27 ekranını yaz.

- Üstte dört rol, altında modüle göre gruplu yetkiler. Role verilemeyecek yetki listede görünmez.
- Kapatırken OnayPenceresi etkilenen rolü ve yetkinin adını söyler. Açarken sormaz.
- Kilitli yetkiler kapalı düğme ve açıklamayla görünür.
- Değişen yetki, yöneticinin kendi rolündeyse yetkilerProvider hemen yenilenir.

TEST: test/widget/roller_test.dart: gruplama, kilitli yetki, onay, hatada geri dönme.
```

### Kontrol

```
flutter test test/birim/yonetim_test.dart test/widget/roller_test.dart
```

İki cihaz veya iki hesapla: yönetici kurumdan `ihale.yaz` yetkisini kaldırır. Kurum uygulamasına dönünce İhalelerim sekmesi ve İhale aç düğmesi kaybolur, yetki geri verilince gelir. Denemeden sonra yetkinin açık bırakıldığı kontrol edilir.

### Kabul ölçütleri

- [ ] Kurumdan `ihale.yaz` kaldırılınca kurum hesabında İhale aç düğmesi, uygulama ön plana gelince kayboluyor.

## Adım 2: Yönetici ataması ve testler

**Bitince:** Denetçi yönetici yapılabilir. Yetki kurallarının hepsi gerçek veritabanında denenmiştir.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/repositories/rol_repository.dart` | Genişler | `rolDegistir` |
| `lib/providers/yonetim_provider.dart` | Genişler | Detaydan rol değiştirme |
| `lib/screens/yonetim/kullanici_detay_screen.dart` | Genişler | "Yöneticilik" kutusu, yalnızca denetçi ve yöneticide |
| `test/widget/kullanici_test.dart` | Genişler | Kutunun kimde göründüğü, onay |
| `test/backend/rol_test.dart` | Yeni | G21, G22, G25 |

Denenen yollar:

| Deneme | Beklenen |
|---|---|
| Uygun yetkiyi kapatıp işlemi dene | Veritabanı işlemi reddeder |
| Firmaya `kazanan.sec` ver | Reddedilir |
| Yöneticiden `rol.yonet` al | Reddedilir |
| `rol_yetki` tablosuna doğrudan yaz | Reddedilir, yönetici de yazamaz |
| Firmayı yönetici yap | Reddedilir |
| Yöneticiye `teklif.incele` satırını elle yaz | Satır yazılır, yönetici yine teklif göremez |

### İş sırası

1. Atama düğmesi ve onayı.
2. Backend testleri. Yetkiyi değiştiren her test, `addTearDown` ile eski hâline getirir.
3. Son test bütün eşleşmeleri `docs/06` ile karşılaştırır, arkada değişiklik kalmadığını gösterir.

### Verilecek prompt

```text
docs/modules/role-management.md "E26 içindeki yönetici ataması" ve "Test senaryoları" bölümlerini oku.

- E26'ya yalnızca denetçi ve yönetici hesaplarında görünen atama düğmesini ekle. Onay ister.
- test/backend/rol_test.dart: modül dokümanındaki bütün senaryolar.
  Yetki değiştiren test, sonunda yetkiyi eski haline getirir (addTearDown), hata olsa bile.
- Ayrıca service_role ile yöneticiye teklif.incele satırı ekle, yöneticinin kapanmış ihalenin tekliflerini
  yine göremediğini doğrula, satırı sil (G25).
```

### Kontrol

```
flutter test test/widget/kullanici_test.dart
flutter test test/backend/rol_test.dart --dart-define-from-file=env/test.json --concurrency=1
flutter test test/backend/rol_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Backend testi bilerek iki kez çalıştırılır. İkincisi kalırsa ilki arkasında değişiklik bırakmıştır.

### Kabul ölçütleri

- [ ] Testler art arda iki kez çalışınca da geçiyor, yani arkasında değişiklik bırakmıyor.
- [ ] Firma hesabında atama düğmesi görünmüyor, fonksiyon elle çağrılınca da reddediyor.
