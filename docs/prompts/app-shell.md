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

Kabul ölçütleri:

- [ ] `flutter test test/birim` geçiyor.
- [ ] `bicim.dart` içinde `double` geçmiyor.

## Adım 2: Tema ve ortak parçalar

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

Kabul ölçütleri:

- [ ] Ekranlarda ve parçalarda doğrudan renk kodu yok, hepsi temadan geliyor.
- [ ] Testler geçiyor.

## Adım 3: Yönlendirme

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

Kabul ölçütleri:

- [ ] Router testleri geçiyor.
- [ ] 30 ekranın adresi `docs/05` ile aynı.
