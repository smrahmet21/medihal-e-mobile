# 7. İzlenebilirlik

Gereksinimden prompt'a, prompt'tan koda ve teste giden yol. Buradaki her dosyanın gerçekten var olduğunu `test/birim/kaynak_test.dart` kontrol eder.

## Ödev maddeleri

| Ödevin istediği | Projedeki karşılığı | Nerede? |
|---|---|---|
| En az 15 tablo, ilişkileriyle | 20 tablo | [04](04-database-design.md) |
| CRUD işlemleri | Ürün, ihale, teklif, kategori, takip, bildirim | [06](06-authentication-authorization.md) |
| En az 15 ekran | 30 ekran | [05](05-ui-ux-guidelines.md) |
| Loading, Error, Empty durumları | `UcDurum` parçası, bütün listelerde | [05](05-ui-ux-guidelines.md) |
| Farklı ekran boyutları | 360 dp'den tablete | [05](05-ui-ux-guidelines.md) |
| Online backend, sahte veri yok | Supabase | [03](03-technical-architecture.md) |
| Kayıt, giriş, çıkış, oturum | Supabase Auth | [06](06-authentication-authorization.md) |
| Backend tarafında yetkilendirme | Satır güvenliği, sütun izni, fonksiyonlar | [06](06-authentication-authorization.md) |
| Birden fazla rol, merkezi yönetim | 4 rol, 15 yetki, E27 ekranı | [role-management](modules/role-management.md) |
| Android veya iOS | Android, APK | [testing prompt'u](prompts/testing.md) |
| PDD dokümanları ve prompt'lar | `docs/` klasörü | [prompts](prompts/README.md) |
| Prompt'ların etkisinin izlenmesi | Prompt günlüğü | [prompt-log](prompts/prompt-log.md) |

## İşlevler

| İşlev | Prompt | Ana kod dosyaları (`lib/`) | Test |
|---|---|---|---|
| F01, F02 | [authentication](prompts/authentication.md) | `services/auth_service.dart`, `providers/oturum_provider.dart`, `screens/giris/` | `test/birim/router_test.dart`, `oturum_provider_test.dart`, `test/widget/giris_test.dart`, `uygulama_test.dart`, `test/backend/oturum_test.dart`, `hesap_test.dart` |
| F03 | [user-management](prompts/user-management.md) | `repositories/kullanici_repository.dart`, `providers/yonetim_provider.dart`, `screens/yonetim/kullanicilar_screen.dart`, `kullanici_detay_screen.dart` | `test/birim/yonetim_test.dart`, `test/widget/kullanici_test.dart`, `test/backend/kullanici_test.dart`, `hesap_test.dart` |
| F04, F05 | [profile-settings](prompts/profile-settings.md) | `repositories/profil_repository.dart`, `providers/profil_provider.dart`, `screens/profil/` | `test/widget/profil_test.dart`, `test/backend/profil_test.dart` |
| F06, F07, F08 | [product-catalog](prompts/product-catalog.md) | `repositories/katalog_repository.dart`, `urun_repository.dart`, `firma_repository.dart`, `screens/firma/`, `screens/yonetim/kategoriler_screen.dart` | `test/widget/urun_test.dart`, `firma_test.dart`, `kategori_test.dart`, `test/backend/katalog_test.dart` |
| F09-F12 | [tender](prompts/tender.md) | `repositories/ihale_repository.dart`, `screens/ihale/` | `test/birim/ihale_test.dart`, `test/widget/ihale_test.dart`, `test/backend/ihale_test.dart` |
| F13 | [tender-questions](prompts/tender-questions.md) | `repositories/soru_repository.dart`, `screens/ihale/sorular_screen.dart` | `test/widget/soru_test.dart`, `test/backend/soru_test.dart` |
| F14, F16, F17 | [bid](prompts/bid.md) | `repositories/teklif_repository.dart`, `providers/teklif_provider.dart`, `screens/teklif/` | `test/birim/teklif_test.dart`, `test/widget/teklif_test.dart`, `test/backend/teklif_test.dart`, `gizlilik_test.dart`, `kazanan_test.dart` |
| F15 | [price-range](prompts/price-range.md) | `models/teklif_araligi.dart`, `widgets/aralik_karti.dart` | `test/birim/teklif_test.dart`, `test/widget/teklif_test.dart`, `test/backend/aralik_test.dart` |
| F18 | [role-management](prompts/role-management.md) | `repositories/rol_repository.dart`, `providers/yonetim_provider.dart`, `screens/yonetim/roller_screen.dart` | `test/birim/yonetim_test.dart`, `test/widget/roller_test.dart`, `kullanici_test.dart`, `test/backend/rol_test.dart` |
| F19 | [notification](prompts/notification.md) | `services/bildirim_akisi_service.dart`, `screens/bildirim/` | `test/widget/bildirim_test.dart`, `test/backend/bildirim_test.dart` |
| F20 | [dashboard](prompts/dashboard.md) | `screens/ana_sayfa/` | `test/widget/ana_sayfa_test.dart`, `test/backend/rapor_test.dart` |
| F21, F22 | [reporting](prompts/reporting.md) | `repositories/rapor_repository.dart`, `kayit_repository.dart`, `screens/denetim/` | `test/birim/rapor_test.dart`, `test/widget/rapor_test.dart`, `test/widget/kayit_test.dart`, `test/backend/rapor_test.dart` |

## Kurallar

"Form" sütunu kullanıcıyı hızlı uyarır, "Veritabanı" sütunu kuralı gerçekten uygular.

| Kural | Form | Veritabanı | Test |
|---|---|---|---|
| G1, G2 | `dogrulama.dart` | `check` kısıtı | `birim/dogrulama_test`, `widget/ihale_test`, `backend/ihale_test` |
| G3 | Listeden seçim | `ihale_kaydet` | `widget/ihale_test`, `backend/ihale_test`, `backend/katalog_test` |
| G4, G5, G8 | `dogrulama.dart` | `not null` ve `check` kısıtı | `birim/dogrulama_test`, `widget/ihale_test`, `backend/ihale_test` |
| G6 | Yalnızca `Text` kullanılır | | `widget/ihale_test`, `birim/kaynak_test` |
| G7 | | `ihale_ozeti.arama_metni` | `backend/ihale_test` |
| G9 | `dogrulama.dart` | `check` ve ikili yabancı anahtar | `birim/dogrulama_test`, `widget/ihale_test`, `backend/ihale_test` |
| G10, G11 | Düğme gizlenir, form açılmaz | `teklif_ver`, `teklif_geri_cek` | `birim/ihale_test`, `widget/teklif_test`, `backend/teklif_test`, `backend/katalog_test` |
| G12 | `bicim.dart`, `dogrulama.dart` | `teklif_ver`, `check` kısıtı | `birim/bicim_test`, `widget/teklif_test`, `backend/teklif_test` |
| G13 | Form dolu açılır | Benzersiz (ihale, firma) | `widget/teklif_test`, `backend/teklif_test` |
| G14, G15 | Düğme gizlenir, sayı istenmez | `teklif` satır kuralı, `teklif_sayisi` | `birim/ihale_test`, `widget/ihale_test`, `widget/teklif_test`, `backend/gizlilik_test` |
| G16 | Onay penceresi | `kazanan_sec`, `ihale_sonucu` birincil anahtarı | `widget/teklif_test`, `backend/kazanan_test`, `backend/gizlilik_test` |
| G17 | Uyarı, engel yok | `teklif_araligi` | `birim/teklif_test`, `widget/teklif_test`, `backend/aralik_test` |
| G18 | Tarih seçici | `ihale_kaydet`, `ihale` silme kuralı | `widget/ihale_test`, `backend/ihale_test` |
| G19 | Neden penceresi | `ihale_iptal`, `teklif_inceleyebilir` | `widget/ihale_test`, `widget/teklif_test`, `backend/ihale_test`, `backend/gizlilik_test` |
| G20 | E03 ekranı | `ozel.yetkim_var`, `firma_oku` kuralı | `birim/router_test`, `widget/giris_test`, `widget/kullanici_test`, `backend/hesap_test`, `backend/kullanici_test`, `backend/katalog_test` |
| G21 | Seçenek yok | Kayıt tetikleyicisi, sütun izni, `rol_degistir` | `widget/giris_test`, `widget/profil_test`, `widget/kullanici_test`, `backend/hesap_test`, `backend/oturum_test`, `backend/profil_test`, `backend/rol_test` |
| G22 | Anahtar kapalı | `rol_yetkisi_degistir`, `teklif_inceleyebilir` | `birim/router_test`, `birim/yonetim_test`, `widget/roller_test`, `backend/oturum_test`, `backend/rol_test`, `backend/gizlilik_test` |
| G23 | Form gönderilmez | `teklif_ver` | `widget/teklif_test`, `backend/teklif_test` |
| G24 | Düğme gizlenir | `ihale_sorulari`, `soru_sor`, `soru_yanitla` | `widget/soru_test`, `backend/soru_test`, `backend/gizlilik_test` |
| G25 | Düğme gizlenir | `teklif_inceleyebilir` | `widget/teklif_test`, `backend/gizlilik_test`, `backend/rol_test` |
| G26 | | `ozel.kayit_yaz`, `islem_kaydi` satır kuralı | `backend/gizlilik_test`, `backend/kullanici_test`, `backend/rol_test`, `backend/rapor_test` |

## Kalite gereksinimleri

| Gereksinim | Nasıl sağlanır? | Test |
|---|---|---|
| K1 | `UcDurum` parçası | `widget/uc_durum_test` ve ekran testlerinde "K1" ile başlayanlar |
| K2 | Satır kuralı, sütun izni, fonksiyon | `test/backend/` testlerinin tamamı arayüz olmadan çalışır |
| K3 | `bicim.dart`, `bigint` sütunlar | `birim/bicim_test`, `birim/kaynak_test`, `backend/teklif_test` |
| K4 | `widgets/kart_listesi.dart`, en çok 560 dp genişlikte form | Her ekran testinde `ekranKurallari`, `widget/kart_listesi_test` |
| K5 | `hatalar.dart` | `birim/hatalar_test` |
| K6 | Veritabanı mesajlarında tutar yazılmaz | `backend/gizlilik_test`, `backend/rapor_test`, `birim/kaynak_test` |
| K7 | Veri yalnızca `repositories/` üzerinden gelir | `birim/kaynak_test` |

## Uçtan uca akışlar

Emülatörde uygulamanın kendisiyle, gerçek test projesine karşı.

| Akış | Kurallar | Test |
|---|---|---|
| İhale açılır, iki firma teklif verir, kazanan seçilir | G13-G17 | `integration_test/teklif_akisi_test.dart` |
| Kurum kayıt olur, onaylanır, ihale açar | G20 | `integration_test/hesap_akisi_test.dart` |
| Denetçi teklifi ancak kapanınca görür, bir şey değiştiremez | G25 | `integration_test/denetim_akisi_test.dart` |
