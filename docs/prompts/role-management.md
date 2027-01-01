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

```text
docs/modules/role-management.md dosyasını oku. E27 ekranını yaz.

- Üstte dört rol, altında modüle göre gruplu yetkiler. Role verilemeyecek yetki listede görünmez.
- Kapatırken OnayPenceresi etkilenen rolü ve yetkinin adını söyler. Açarken sormaz.
- Kilitli yetkiler kapalı düğme ve açıklamayla görünür.
- Değişen yetki, yöneticinin kendi rolündeyse yetkilerProvider hemen yenilenir.

TEST: test/widget/roller_test.dart: gruplama, kilitli yetki, onay, hatada geri dönme.
```

Kabul ölçütleri:

- [ ] Kurumdan `ihale.yaz` kaldırılınca kurum hesabında İhale aç düğmesi, uygulama ön plana gelince kayboluyor.

## Adım 2: Yönetici ataması ve testler

```text
docs/modules/role-management.md "E26 içindeki yönetici ataması" ve "Test senaryoları" bölümlerini oku.

- E26'ya yalnızca denetçi ve yönetici hesaplarında görünen atama düğmesini ekle. Onay ister.
- test/backend/rol_test.dart: modül dokümanındaki bütün senaryolar.
  Yetki değiştiren test, sonunda yetkiyi eski haline getirir (addTearDown), hata olsa bile.
- Ayrıca service_role ile yöneticiye teklif.incele satırı ekle, yöneticinin kapanmış ihalenin tekliflerini
  yine göremediğini doğrula, satırı sil (G25).
```

Kabul ölçütleri:

- [ ] Testler art arda iki kez çalışınca da geçiyor, yani arkasında değişiklik bırakmıyor.
- [ ] Firma hesabında atama düğmesi görünmüyor, fonksiyon elle çağrılınca da reddediyor.
