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

Kabul ölçütleri:

- [ ] Kurum, firma ve denetçi kendine uygun formu görüyor.
- [ ] Yetki testleri geçiyor.

## Adım 2: Ayarlar ve şifre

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

Kabul ölçütleri:

- [ ] Şifre değişince eski şifreyle girilemiyor.
- [ ] Çıkıştan sonra başka rolle girince önceki kullanıcının hiçbir verisi görünmüyor.
