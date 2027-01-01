# Modül: Rol ve Yetki Yönetimi

Prompt: [prompts/role-management.md](../prompts/role-management.md) | İşlev: F18 | Ekranlar: E27, E26 içindeki yönetici ataması

## Amaç ve kapsam

Hangi rolün ne yapabileceği tek yerden, veritabanından yönetilir. Yönetici bir yetkiyi kapatınca hem ekranlar hem veritabanı hemen buna uyar.

Yeni rol eklenmez. Her rolün sahiplik kuralları (kendi ihalesi, kendi teklifi) veritabanı fonksiyonlarında yazılıdır, ekrandan eklenecek bir rol bunlara sahip olmazdı.

## Veri

Tablolar: `rol`, `yetki`, `rol_yetki`, `profil.rol_kodu`.

| Model | Alanlar |
|---|---|
| `Rol` | enum: yonetici, kurum, firma, denetci; adı ve sekmeleri |
| `YetkiTanimi` | kod, ad, modul. Kodda `Yetki` adı, yetki kodlarının sabitlerine ayrıldığı için bu ad kullanılır |
| `RolYetkileri` | rol, yetki kodları kümesi |

## Ekran

### E27 Roller ve Yetkiler

- Üstte rol seçimi, altında o rolün yetkileri modüle göre gruplu açma kapama düğmeleriyle.
- Açarken sorulmaz. Kapatmadan önce sorulur: "Kurum rolünden 'İhale açma ve düzenleme' yetkisi kaldırılsın mı? Bütün kurum hesapları etkilenir."
- Kilitli olanlar: yönetici rolünde `rol.yonet` ve `kullanici.yonet`. Yanında "Kaldırılırsa kimse geri veremez." yazar.
- Role uymayan yetki verilemez. Örneğin firma rolünde `kazanan.sec` listede görünmez. İzin verilen eşleşmeler `yetki` tablosunun yanında `rol_yetkisi_degistir` içinde tanımlıdır:

| Yetki | Verilebileceği roller |
|---|---|
| `ihale.oku`, `firma.oku` | Hepsi |
| `rapor.oku`, `kayit.oku` | Yönetici, denetçi |
| `ihale.yaz`, `soru.yanitla`, `kazanan.sec` | Kurum |
| `soru.sor`, `teklif.ver`, `urun.yaz`, `takip.yaz` | Firma |
| `teklif.incele` | Kurum, denetçi |
| `kullanici.yonet`, `rol.yonet`, `kategori.yonet` | Yönetici |

### E26 içindeki yönetici ataması

Denetçi hesabı yönetici yapılabilir, yönetici hesabı denetçiye döndürülebilir. İkisi de onay ister. Düğme ayrı bir "Yöneticilik" kutusundadır. Kurum, firma ve yöneticinin kendi hesabında bu kutu bulunmaz.

## İş kuralları

G21, G22, G25 ([02](../02-functional-requirements.md)).

Kimse kendi rolünü değiştiremediği için sistemde her zaman en az bir yönetici kalır.

## Backend

| İşlem | Çağrı |
|---|---|
| Okuma | `rol`, `yetki`, `rol_yetki` |
| Yetki açma ve kapama | `rpc('rol_yetkisi_degistir')` |
| Yönetici atama | `rpc('rol_degistir')` |

Kullanıcının kendi yetkileri oturum açılınca okunur ve `yetkilerProvider` içinde tutulur. Uygulama ön plana her geldiğinde yeniden okunur.

## Yetki

`rol.yonet`.

## Hata ve doğrulama

Fonksiyon izin verilmeyen eşleşmeyi, kilitli yetkiyi ve bilinmeyen kodu reddeder. İşlem başarısızsa düğme eski konumuna döner.

## Diğer modüllerle ilişki

Bütün modüller. Yetkisi kalkan ekranın sekmesi ve kısayolu kaybolur.

## Test senaryoları

- `ihale.yaz` kurumdan kaldırılınca kurum ihale açamaz, geri verilince açabilir. Test sonunda yetki eski haline döner.
- Yönetici rolünden `rol.yonet` kaldırılamaz.
- Yöneticiye `teklif.incele`, firmaya `kazanan.sec` verilemez.
- `rol_yetki` tablosuna doğrudan yazılamaz.
- Firma hesabı yönetici yapılamaz. Yönetici kendi rolünü değiştiremez.
- Yöneticiye `teklif.incele` satırı doğrudan tabloya yazılsa bile yönetici kapanmış ihalenin tekliflerini göremez (G25).
