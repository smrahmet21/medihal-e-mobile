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

```text
docs/modules/user-management.md dosyasını oku. E25 ekranını yaz.

- Sekmeler: Onay bekleyen (sayısıyla), Onaylı, Askıda. Arama ad, kuruluş ve e-postada, turkceKucult ile.
- Onay bekleyenler eskiden yeniye, diğerleri ada göre.
- Kuruluş adı kurum veya firma ilişkisinden gelir, ikisi de yoksa boş kalır. Denetçi satırı bozulmamalı.
- 30'ar yüklenir.

TEST: üç sekme, üç durum, denetçi satırı.
```

Kabul ölçütleri:

- [ ] Yönetici bütün hesapları görüyor, kurum hesabıyla `/yonetim/kullanicilar` adresi Ana Sayfa'ya dönüyor.

## Adım 2: Detay ve durum değiştirme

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

Kabul ölçütleri:

- [ ] Yeni kayıt olan kurum, yönetici onayından sonra Yenile'ye basınca uygulamaya giriyor.
- [ ] Askıya alınan hesap yöneticinin yazdığı nedeni görüyor.
- [ ] Testler geçiyor.
