# Prompt: Giriş ve Kayıt

| | |
|---|---|
| Faz | 3 |
| Ön koşul | [app-shell](app-shell.md). Supabase'de iki projede de "Confirm email" kapalı |
| Gereksinim | F01, F02 / G20, G21 |
| Doküman | [06](../06-authentication-authorization.md) |
| Üretilen | `services/supabase_service.dart`, `services/auth_service.dart`, `repositories/profil_repository.dart`, `repositories/katalog_repository.dart` (yalnızca şehir), `providers/oturum_provider.dart`, `screens/giris/` |

## Bağlam

1. **Amaç ve kapsam:** Kayıt, giriş, çıkış, oturumun hatırlanması ve onaysız hesabın bekletilmesi. Şifre değiştirme [profile-settings](profile-settings.md) içindedir. "Şifremi unuttum" yoktur.
2. **Veri modelleri:** `Profil` (id, rol, adSoyad, eposta, telefon, vergiNo, durum, durumNotu), `Oturum` (OturumYok, OturumBekliyor, OturumAcik), `Sehir`.
3. **Tablolar:** `profil`, `rol_yetki`, `sehir`. `kurum`, `firma` ve `bildirim_tercihi` satırlarını veritabanı tetikleyicisi oluşturur, uygulama yazmaz.
4. **Ekranlar:** E01 Giriş, E02 Kayıt, E03 Hesap Durumu. Davranışları `docs/06` içindedir.
5. **İşlemler ve iş kuralları:** Yeni hesap beklemede başlar (G20). Yönetici seçeneği yoktur (G21).
6. **Backend iletişimi:** `signUp` (data: rol, ad_soyad, kurulus_adi, vergi_no, sehir_id), `signInWithPassword`, `signOut`, `onAuthStateChange`.
7. **Yetki:** E01 ve E02 oturumsuz, E03 yalnızca onaysız hesap içindir. Yetki kodları `rol_yetki` tablosundan okunur.
8. **Hata ve doğrulama:** Hatalı girişte tek mesaj: "E-posta veya şifre yanlış." Kayıt tetikleyicisinin hatası genel mesajla gelir, bu yüzden form önce kendisi kontrol eder.
9. **Diğer modüller:** Bütün ekranlar `oturumProvider` ve `yetkilerProvider` kullanır.
10. **Test senaryoları:** Adım 2'de.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Oturum

**Bitince:** Uygulama kimin girdiğini, rolünü ve yetkilerini bilir. Kapanıp açılınca oturum sürer.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/services/supabase_service.dart` | Yeni | `supabaseProvider`, `supabaseBaslat()`. 10 saniyelik istek süresi |
| `lib/services/auth_service.dart` | Yeni | `girisYap`, `kayitOl`, `cikisYap`, `oturumDegisimi` |
| `lib/models/profil.dart` | Yeni | `Profil` |
| `lib/models/sehir.dart` | Yeni | `Sehir`, kayıt formundaki liste için |
| `lib/repositories/profil_repository.dart` | Yeni | `kendim(id)`: profil ve rolünün yetkileri tek istekte |
| `lib/repositories/katalog_repository.dart` | Yeni | `sehirler()` |
| `lib/providers/oturum_provider.dart` | Yeni | `kullaniciKimligiProvider`, `oturumProvider`, `yetkilerProvider` |
| `lib/providers/katalog_provider.dart` | Yeni | `sehirlerProvider` |
| `lib/core/router.dart` | Genişler | Gerçek oturuma bağlanır, oturum değişince adres yeniden kontrol edilir |
| `lib/main.dart`, `lib/uygulama.dart` | Genişler | Supabase başlatılır, oturum öğrenilene kadar ekran açılmaz |
| `test/birim/oturum_provider_test.dart` | Yeni | Oturum durumları, bağlantı hatası, kullanıcı değişince sıfırlanma |
| `test/birim/modeller_test.dart` | Yeni | `Profil.fromJson`, bilinmeyen rol ve durum |

### İş sırası

1. Supabase bağlantısı ve giriş servisi.
2. Modeller, sonra repository.
3. `kullaniciKimligiProvider`. Kullanıcıya ait her sağlayıcı bunu izler, çıkışta hepsi kendiliğinden sıfırlanır.
4. `oturumProvider`: kimlik, profil, yetkiler ve hesap durumu buradan okunur.
5. Yönlendiriciyi bağla.

```mermaid
flowchart LR
    K[kullaniciKimligi] --> O[oturum]
    O --> R[rol]
    O --> Y[yetkiler]
    R --> T[Sekmeler ve adresler]
    Y --> T
```

### Verilecek prompt

```text
docs/06-authentication-authorization.md "Kimlik doğrulama" bölümünü oku.

- supabase_service.dart: SupabaseClient sağlayıcısı. Uygulamada Supabase.instance yalnızca burada geçer.
- auth_service.dart: kayitOl, girisYap, cikisYap, oturum değişikliği akışı. Hataları hatayaCevir ile çevir.
- profil_repository.dart: kendi profilini ve rolünün yetki kodlarını okur.
- oturum_provider.dart: AsyncNotifier<Oturum>.
  Oturum açılınca profil ve yetkiler okunur; durum onayli ise OturumAcik, değilse OturumBekliyor.
  Profil okunamazsa (bağlantı) oturum kapatılmaz, hata durumu gösterilir ve yeniden denenir.
  Uygulama ön plana gelince profil ve yetkiler yeniden okunur.
- Çıkışta kullanıcıya ait bütün sağlayıcılar sıfırlanır. Bunu her sağlayıcıyı tek tek saymadan yap:
  kullanıcı verisi tutan sağlayıcılar kullanıcı kimliğini izlesin (ref.watch), kimlik değişince
  kendiliğinden yenilensin.
- router.dart: yonlendir fonksiyonunu gerçek oturuma bağla.

SINIRLAR
- Şifreyi ve oturum anahtarını loga yazma, saklama. Oturumu supabase_flutter saklar.
```

### Kontrol

```
flutter test test/birim/oturum_provider_test.dart test/birim/router_test.dart
```

Emülatörde: örnek kurum hesabıyla gir, uygulamayı kapat ve aç, sonra uçak modunda aç. İlkinde Ana Sayfa, ikincisinde "Bağlantı kurulamadı" ve Yeniden dene düğmesi görünür, giriş ekranı görünmez.

### Kabul ölçütleri

- [ ] Örnek kurum hesabıyla girişten sonra uygulama kapatılıp açılınca oturum sürüyor.
- [ ] Uçak modunda açılınca kullanıcı çıkış yapmış sayılmıyor.

## Adım 2: Ekranlar

**Bitince:** Yeni kullanıcı kayıt olur ve onay bekler. Onaylı kullanıcı girer ve rolünün sekmelerini görür.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/screens/giris/giris_screen.dart` | Yeni | E01: e-posta, şifre, kayıt bağlantısı |
| `lib/screens/giris/kayit_screen.dart` | Yeni | E02: hesap türüne göre değişen alanlar |
| `lib/screens/giris/hesap_durumu_screen.dart` | Yeni | E03: durum metni, yöneticinin notu, Yenile, Çıkış yap |
| `lib/widgets/sifre_alani.dart` | Yeni | Göster/gizle düğmeli şifre alanı |
| `lib/core/router.dart` | Genişler | E01-E03 geçici sayfa yerine gerçek ekranlara bağlanır |
| `test/widget/giris_test.dart` | Yeni | Üç ekranın davranışı, sahte `AuthService` ile |
| `test/backend/oturum_test.dart` | Yeni | Servis ve repository gerçek sunucuyla |
| `test/backend/hesap_test.dart` | Genişler | Yönetici rolüyle kayıt ve beklemedeki hesap |

Kayıt formunun alanları:

| Alan | Kurum | Firma | Denetçi |
|---|---|---|---|
| Ad soyad, e-posta, şifre, şifre tekrar | Var | Var | Var |
| Kuruluş adı, vergi numarası, şehir | Var | Var | Yok |

### İş sırası

1. `SifreAlani`, iki ekranda da kullanılır.
2. Giriş ekranı, sonra kayıt ekranı. İkisi de `FormSayfasi` üstüne kurulur.
3. Hesap Durumu ekranı.
4. Widget testleri, ardından gerçek sunucuyla backend testleri.

### Verilecek prompt

```text
docs/06 "Kayıt", "Giriş ve oturum", "Hesap Durumu" bölümlerini ve docs/05 "Formlar" bölümünü oku.
screens/giris/ içine giris_screen.dart, kayit_screen.dart ve hesap_durumu_screen.dart yaz.

- Kayıt: hesap türü seçilince alanlar değişir. Denetçide kuruluş adı, vergi numarası ve şehir yoktur.
  Hesap türlerinin altında bir cümlelik açıklama bulunur.
- Şifre alanında göster/gizle düğmesi vardır. Otomatik doldurma ipuçlarını (autofillHints) ekle.
- Hesap Durumu: duruma göre metin, yöneticinin notu, Yenile ve Çıkış yap.
- Klavye açıkken gönder düğmesine ulaşılabilmelidir.

TESTLER
- test/widget/giris_test.dart: boş form, geçersiz e-posta, yanlış şifre mesajı, gönderirken kapalı düğme,
  hesap türüne göre değişen alanlar. Sahte AuthService kullan.
- test/backend/oturum_test.dart: auth_service ve repository kodu gerçek test projesiyle denenir. Doğru ve yanlış giriş,
  kayıt, kullanılmış vergi numarası, dört rolün yetkileri, sunucuya ulaşılamaması.
- test/backend/hesap_test.dart içine ekle: rol olarak yonetici gönderilen kayıt hesap oluşturmaz (G21),
  yeni hesap beklemede başlar ve ihale listesini boş görür (G20).
```

### Kontrol

```
flutter test test/widget/giris_test.dart
flutter test test/backend/oturum_test.dart test/backend/hesap_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Emülatörde dört örnek hesapla sırayla girilir ve alt çubuktaki sekmeler `docs/05` "Gezinme" bölümüyle karşılaştırılır.

### Kabul ölçütleri

- [ ] Yeni kayıt, Hesap Durumu ekranına düşüyor. Durum panelden `onayli` yapılıp Yenile'ye basılınca Ana Sayfa açılıyor.
- [ ] Dört rolle girişte doğru sekmeler görünüyor.
- [ ] Bütün testler geçiyor.
