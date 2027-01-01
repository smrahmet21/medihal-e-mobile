# Modül: Kullanıcı Yönetimi

Prompt: [prompts/user-management.md](../prompts/user-management.md) | İşlev: F03 | Ekranlar: E25, E26

## Amaç ve kapsam

Yönetici yeni hesapları inceler, onaylar, gerektiğinde askıya alır. Böylece hastane olmayan biri kurum adına ihale açamaz.

Hesap silme yoktur: geçmiş ihale ve teklif kayıtları sahipsiz kalmamalıdır. Hesap silmek yerine askıya alınır.

## Veri

Tablolar: `profil`, `kurum`, `firma`, `rol`.

| Model | Alanlar |
|---|---|
| `Kullanici` | id, adSoyad, eposta, telefon, vergiNo, rol, durum, durumNotu, kurulusAdi, sehirAdi, olusturuldu |
| `HesapDurumu` | enum: beklemede "Onay bekliyor", onayli "Onaylı", askida "Askıda" |

`kurulusAdi`, kurum veya firma adıdır, denetçi ve yöneticide boştur.

## Ekranlar

### E25 Kullanıcılar

- Sekmeler: Onay bekleyen (sayısıyla), Onaylı, Askıda.
- Ad, kuruluş veya e-postaya göre arama, role göre süzme.
- Onay bekleyenler eskiden yeniye, diğer iki sekme ad soyada göre sıralanır. Boş durum: "Onay bekleyen hesap yok."
- Kartta ad soyad, altında kuruluş, e-posta ve rol yazar. Onay bekleyende kayıt tarihi de görünür.
- 30'ar yüklenir, aşağı indikçe devamı gelir. Arama veya süzgeç sonucu azaltınca kalan sayfalar da yüklenir, yoksa henüz inmemiş hesap bulunamazdı.

### E26 Kullanıcı Detayı

- Kuruluş adı, vergi numarası, şehir, yetkili kişi, e-posta, telefon, kayıt tarihi, durum.
- Düğmeler:

| Durum | Düğme |
|---|---|
| Beklemede | Onayla, Reddet |
| Onaylı | Askıya al |
| Askıda | Askıdan çıkar |

- Reddet ve Askıya al neden ister. Kullanıcı bu nedeni E03'te görür. Reddedilen hesap askıda durumuna geçer.
- Onayla düğmesi, kuruluş adını ve vergi numarasını son kez gösterip sorar. Askıdan çıkarma sormaz, çünkü geri alınabilir.
- Denetçi ve yönetici hesabında "Yönetici yap" veya "Yöneticilikten çıkar" bulunur ([role-management](role-management.md)).
- Yönetici kendi hesabını açarsa düğme yoktur, "Kendi hesabınızı değiştiremezsiniz." yazar.

## İş kuralları

G20, G21 ([02](../02-functional-requirements.md)). Askıya alınan firmanın verilmiş teklifleri silinmez, kurum ihale kapanınca onları da görür.

## Backend

| İşlem | Çağrı |
|---|---|
| Liste ve detay | `profil` ile `kurum(ad, sehir)`, `firma(ad, sehir)` ilişkisi |
| Durum değiştirme | `rpc('hesap_durumu_degistir')` |

Fonksiyon durumu değiştirir, kullanıcıya `hesap` türünde bildirim yazar ve işlem kaydı oluşturur.

## Yetki

`kullanici.yonet`. Diğer roller `profil` tablosunda yalnızca kendi satırını görür.

## Hata ve doğrulama

- Askıya alma nedeni 5-300 karakterdir.
- İki yönetici aynı anda işlem yaparsa son durum yeniden okunur ve ekrana yansır.

## Diğer modüllerle ilişki

Kayıt ve hesap durumu ekranı [06](../06-authentication-authorization.md), ana sayfadaki onay bekleyen sayısı [dashboard](dashboard.md).

## Test senaryoları

- Beklemedeki kurum ihale açamaz, onaylanınca açabilir.
- Askıya alınan kullanıcı, oturumu açıkken bile bir sonraki istekte veri göremez.
- Yönetici kendi durumunu değiştiremez.
- Kurum, firma ve denetçi `hesap_durumu_degistir` çağırınca reddedilir.
- Kurum `profil` tablosunu okuyunca yalnızca kendi satırını alır.
