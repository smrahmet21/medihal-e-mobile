# Prompt: Profil ve Ayarlar

| | |
|---|---|
| Faz | 4 |
| Ön koşul | [authentication](authentication.md) |
| Gereksinim | F04, F05 / G20, G21 |
| Modül | [profile-settings](../modules/profile-settings.md) |
| Üretilen | `repositories/profil_repository.dart` (genişler), `providers/profil_provider.dart`, `screens/profil/` |

## Bağlam

1. **Amaç ve kapsam:** Kullanıcı kendi bilgilerini görür ve düzenler, şifresini değiştirir, bildirim tercihlerini seçer, çıkış yapar.
2. **Veri modelleri:** `Profil`, `Kurum`, `Firma`, `BildirimTercihi`.
3. **Tablolar:** `profil`, `kurum`, `firma`, `bildirim_tercihi`.
4. **Ekranlar:** E11, E12, E13, E14.
5. **İşlemler ve iş kuralları:** Ad soyad 2-120, telefon boş veya 10-20 karakter, adres en çok 300, tanıtım en çok 1000, şifre en az 8 karakter. Kuruluş adı, vergi numarası, e-posta ve rol değişmez.
6. **Backend iletişimi:** `update` yalnızca izinli sütunlarla. Şifre için `signInWithPassword`, ardından `updateUser`.
7. **Yetki:** Kendi satırı. Kilitli alanlar sütun izniyle korunur.
8. **Hata ve doğrulama:** "Şu anki şifreniz yanlış." İki tablodan biri kaydedilemezse hangisi olduğu söylenir.
9. **Diğer modüller:** Tercihleri bildirim modülü kullanır. Çıkış `authentication` içindeki servisle yapılır.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Profil ve düzenleme

**Bitince:** Kullanıcı bilgilerini görür ve değiştirebildiklerini düzenler. Kilitli alanlar yalnızca okunur.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/kurum.dart` | Yeni | `Kurum` |
| `lib/models/profil.dart` | Genişler | `ProfilAyrintisi`: profil ve varsa kurumu ya da firması |
| `lib/repositories/profil_repository.dart` | Genişler | `ayrintilar`, `profilKaydet`, `kurumKaydet`, `firmaKaydet` |
| `lib/providers/profil_provider.dart` | Yeni | `profilimProvider`: okuma ve kaydetme |
| `lib/core/dogrulama.dart` | Genişler | `adres`, `tanitim` |
| `lib/core/hatalar.dart` | Genişler | "Adres en çok 300 karakter olabilir." gibi üst sınır mesajları |
| `lib/widgets/sehir_alani.dart` | Yeni | 81 ilden seçim. Kayıt formu da bunu kullanır |
| `lib/screens/giris/kayit_screen.dart` | Genişler | Kendi şehir listesi yerine ortak parçayı kullanır |
| `lib/screens/profil/profil_screen.dart` | Yeni | E11 |
| `lib/screens/profil/profil_duzenle_screen.dart` | Yeni | E12 |
| `lib/core/router.dart` | Genişler | E11 ve E12 |
| `test/widget/profil_test.dart` | Yeni | Dört rolde görünen alanlar ve menü |
| `test/backend/profil_test.dart` | Yeni | Kendi bilgisi değişir, kilitli alan ve başkasının bilgisi değişmez |

Değişen ve kilitli alanlar:

| Alan | Kurum | Firma | Denetçi, yönetici |
|---|---|---|---|
| Ad soyad, telefon | Değişir | Değişir | Değişir |
| Şehir, tanıtım | Değişir | Değişir | Yok |
| Adres | Değişir | Yok | Yok |
| Kuruluş adı, vergi numarası | Kilitli | Kilitli | Yok |
| E-posta, rol | Kilitli | Kilitli | Kilitli |

### İş sırası

1. Model ve okuma sorgusu.
2. Kaydetme. İki tablo ayrı güncellenir, ikincisi kaydedilemezse hatada hangisi olduğu yazar.
3. Profil ekranı ve role göre menü.
4. Düzenleme formu.

### Verilecek prompt

```text
docs/modules/profile-settings.md dosyasını oku. E11 ve E12'yi yaz.

- Güncellemede yalnızca izinli sütunları gönder: profil (ad_soyad, telefon), kurum (sehir_id, adres,
  tanitim), firma (sehir_id, tanitim). Bütün modeli toJson ile gönderme, izinsiz sütun 42501 döndürür.
- Kilitli alanlar düzenleme kutusu olarak değil, bilgi satırı olarak görünür.
- Menü öğeleri rol ve yetkiye göre süzülür.

TESTLER
- test/widget/profil_test.dart: dört rolde doğru alanlar.
- test/backend/profil_test.dart: kullanıcı rol_kodu, durum, vergi_no ve kuruluş adını değiştiremez,
  başkasının profilini değiştiremez.
```

### Kontrol

```
flutter test test/widget/profil_test.dart
flutter test test/backend/profil_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Dört rolün örnek hesabıyla Profil sekmesi açılır, görünen alanlar yukarıdaki tabloyla karşılaştırılır.

### Kabul ölçütleri

- [ ] Kurum, firma ve denetçi kendine uygun formu görüyor.
- [ ] Yetki testleri geçiyor.

## Adım 2: Ayarlar ve şifre

**Bitince:** Kullanıcı bildirimlerini seçer, şifresini değiştirir ve çıkış yapar.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/bildirim_tercihi.dart` | Yeni | `BildirimTercihi`, `TercihTuru` |
| `lib/repositories/profil_repository.dart` | Genişler | `tercih`, `tercihKaydet` |
| `lib/providers/profil_provider.dart` | Genişler | `bildirimTercihiProvider` |
| `lib/services/auth_service.dart` | Genişler | `sifreDegistir` |
| `lib/core/ortam.dart` | Genişler | `surum` |
| `lib/screens/profil/ayarlar_screen.dart` | Yeni | E13 |
| `lib/screens/profil/sifre_degistir_screen.dart` | Yeni | E14 |
| `lib/core/router.dart` | Genişler | E13 ve E14 |
| `lib/screens/gecici_screen.dart` | Genişler | Çıkış düğmesi kaldırılır, yeri artık Ayarlar |
| `test/widget/profil_test.dart` | Genişler | Tercih, çıkış onayı ve şifre formu |
| `test/backend/profil_test.dart` | Genişler | Şifrenin gerçekten değişmesi |

### İş sırası

1. Tercih modeli, okuma ve kaydetme.
2. Ayarlar ekranı. Düğme önce değişir, kaydedilemezse geri döner.
3. Şifre değiştirme servisi ve formu.
4. Çıkış düğmesi. Onay ister, internet yokken de çalışır.

### Verilecek prompt

```text
docs/modules/profile-settings.md dosyasındaki E13 ve E14 bölümlerini,
docs/modules/notification.md dosyasındaki "E13 içindeki tercihler" bölümünü oku, iki ekranı yaz.

- Tercih düğmesi değişince hemen kaydedilir. Kayıt başarısızsa düğme eski haline döner ve mesaj çıkar.
- Uygulama sürümünü paket eklemeden göster: --dart-define ile gelen SURUM, yoksa "geliştirme".
- Şifre değişiminde önce şu anki şifre doğrulanır. Doğrulama sırasında oturum değişikliği olayı
  kullanıcıyı başka ekrana atmamalı.
- Çıkış onay ister.

TESTLER
- test/widget/profil_test.dart içine: tercih kaydedilemeyince eski haline dönme, çıkış onayı,
  yanlış şu anki şifre, aynı yeni şifre, farklı tekrar.
- test/backend/profil_test.dart içine: yanlış şifreyle değişmez, değişince eskisiyle girilemez.
```

### Kontrol

```
flutter test test/widget/profil_test.dart
flutter test test/backend/profil_test.dart --dart-define-from-file=env/test.json --concurrency=1
flutter run --dart-define-from-file=env/uygulama.json --dart-define=SURUM=1.0.0
```

Son komutla açılan uygulamada Ayarlar ekranı "1.0.0" yazar, `SURUM` verilmezse "geliştirme" yazar. Uçak modunda tercih değiştirilince düğme eski yerine dönmelidir.

### Kabul ölçütleri

- [ ] Şifre değişince eski şifreyle girilemiyor.
- [ ] Çıkıştan sonra başka rolle girince önceki kullanıcının hiçbir verisi görünmüyor.
