# Modül: Profil ve Ayarlar

Prompt: [prompts/profile-settings.md](../prompts/profile-settings.md) | İşlevler: F04, F05 | Ekranlar: E11, E12, E13, E14

## Amaç ve kapsam

Kullanıcı kendi bilgilerini görür ve düzenler, şifresini değiştirir, bildirim tercihlerini seçer ve çıkış yapar.

## Veri

Tablolar: `profil`, `kurum`, `firma`, `bildirim_tercihi`.

| Model | Alanlar |
|---|---|
| `Profil` | id, rol, adSoyad, eposta, telefon, vergiNo, durum, durumNotu |
| `Kurum` | id, ad, sehirId, sehirAdi, adres, tanitim |
| `BildirimTercihi` | yeniIhale, sonuc, soru |

`Firma` modeli [product-catalog](product-catalog.md) modülündedir.

## Ekranlar

### E11 Profil

- Ad soyad, rol, kuruluş adı, şehir, e-posta, telefon, vergi numarası.
- Menü: Profili düzenle, role ait kısayollar, Ayarlar. Kısayol, kullanıcının yetkisi olan ama alt çubukta sekmesi bulunmayan ekrandır. Örneğin firmada Ürünlerim ve Takip ettiklerim, denetçide İşlem kayıtları.
- Firma, "Firma sayfamı gör" ile E09'u başkasının göreceği haliyle açar.

### E12 Profil Düzenle

- Herkes: ad soyad, telefon.
- Kurum: şehir, adres, tanıtım. Firma: şehir, tanıtım.
- Kuruluş adı, vergi numarası, e-posta ve rol kilitli görünür: "Bu bilgiler onaylandığı için değiştirilemez."

### E13 Ayarlar

- Bildirim tercihleri ([notification](notification.md)).
- Şifre değiştir, uygulama sürümü, Çıkış yap.

### E14 Şifre Değiştir

- Şu anki şifre, yeni şifre, yeni şifre tekrar.
- Şu anki şifre önce yeniden giriş yapılarak doğrulanır. Böylece açık kalmış telefonu alan biri şifreyi değiştiremez.

## İş kuralları

G20, G21 ([02](../02-functional-requirements.md)). Telefon boş olabilir, doluysa 10-20 karakter; rakam, boşluk ve `+` içerir. Adres en çok 300, tanıtım en çok 1000 karakterdir. Yeni şifre en az 8 karakterdir ve eskisinden farklıdır.

## Backend

| İşlem | Çağrı |
|---|---|
| Okuma | `profil` ile `kurum` veya `firma` ilişkisi |
| Düzenleme | `profil` ve `kurum` ya da `firma`, yalnızca izin verilen sütunlar |
| Şifre | `signInWithPassword` ile doğrulama, `updateUser` ile değiştirme |
| Çıkış | `signOut` |

İki tablo ayrı ayrı güncellenir. İkincisi başarısız olursa kullanıcıya hangi bilginin kaydedilmediği söylenir.

## Yetki

Kullanıcı yalnızca kendi satırını günceller. Kilitli alanlar sütun izniyle korunur, uygulama göndermeye çalışsa da `42501` döner.

## Hata ve doğrulama

Şu anki şifre yanlışsa: "Şu anki şifreniz yanlış." Şifre hiçbir hata mesajında ve logda görünmez.

## Diğer modüllerle ilişki

Çıkışta bütün sağlayıcılar sıfırlanır ve bildirim akışı kapanır ([06](../06-authentication-authorization.md)).

## Test senaryoları

- Kullanıcı `rol_kodu`, `durum`, `vergi_no` ve kuruluş adını değiştiremez.
- Kullanıcı başkasının profilini değiştiremez.
- Yanlış şu anki şifreyle şifre değişmez.
- Çıkıştan sonra başka hesapla girince önceki hesabın verisi görünmez.
- E12 role göre doğru alanları gösterir.
