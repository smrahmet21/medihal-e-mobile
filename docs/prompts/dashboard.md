# Prompt: Ana Sayfa

| | |
|---|---|
| Faz | 8 |
| Ön koşul | Faz 4-7'deki ekranlar, çünkü kartlar onlara gider |
| Gereksinim | F20 / G14, G25 |
| Modül | [dashboard](../modules/dashboard.md) |
| Üretilen | `models/ana_sayfa_ozeti.dart`, `providers/ana_sayfa_provider.dart`, `screens/ana_sayfa/ana_sayfa_screen.dart` |

## Bağlam

1. **Amaç ve kapsam:** Kullanıcının bekleyen işini gösteren giriş ekranı. Dört rol için dört içerik, tek ekran.
2. **Veri modelleri:** `AnaSayfaOzeti`, `Ihale`.
3. **Tablolar:** Doğrudan tablo okunmaz.
4. **Ekranlar:** E04. Rol tabloları modül dokümanında.
5. **İşlemler ve iş kuralları:** Yönetici ve denetçi açık ihalelerin teklif sayısını göremez.
6. **Backend iletişimi:** `rpc('ana_sayfa_ozeti')` ve `ihale_ozeti` (en çok 5 satır).
7. **Yetki:** Kart ve kısayollar `yetkilerProvider` ile süzülür.
8. **Hata ve doğrulama:** Sayılar ve liste ayrı yüklenir, biri hata verince diğeri görünür.
9. **Diğer modüller:** Kartlar ilgili ekranı süzgeciyle açar. İhale, teklif ve onay işlemleri özeti yeniler.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Ana Sayfa

**Bitince:** Her rol uygulamayı açınca kendisini bekleyen işi görür ve tek dokunuşla oraya gider.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/ana_sayfa_ozeti.dart` | Yeni | `AnaSayfaOzeti`: role ait sayılar |
| `lib/models/ihale.dart` | Genişler | `sonucBekliyor`: kapandı ama kazananı seçilmedi |
| `lib/repositories/rapor_repository.dart` | Yeni | `anaSayfa()` |
| `lib/repositories/ihale_repository.dart` | Genişler | En çok 5 kayıtlık listeler: `alandakiAciklar`, `sonAcilanlar`, `sonKapananlar` |
| `lib/providers/ana_sayfa_provider.dart` | Yeni | `anaSayfaOzetiProvider`, `anaSayfaListesiProvider`, `anaSayfayiYenile()` |
| `lib/providers/ihale_provider.dart`, `lib/providers/teklif_provider.dart`, `lib/providers/urun_provider.dart`, `lib/providers/yonetim_provider.dart` | Genişler | Sayıyı değiştiren işlemden sonra ana sayfayı yeniler |
| `lib/widgets/sayi_karti.dart` | Yeni | `SayiKarti`, `SayiIzgarasi` |
| `lib/screens/ana_sayfa/ana_sayfa_screen.dart` | Yeni | E04 ve dört rolün içerik tanımı |
| `lib/core/router.dart` | Genişler | E04. Liste ekranları adresteki süzgeçle açılır: `/ihalelerim?sekme=kapali` |
| `lib/screens/ihale/ihaleler_screen.dart`, `lib/screens/ihale/ihalelerim_screen.dart`, `lib/screens/teklif/tekliflerim_screen.dart`, `lib/screens/yonetim/kullanicilar_screen.dart` | Genişler | Kartın istediği sekme veya süzgeçle açılır |
| `test/widget/ana_sayfa_test.dart` | Yeni | Dört rol, kapatılan yetki, hata, ürünsüz firma |
| `test/backend/rapor_test.dart` | Yeni | Her rolün yalnızca kendi sayılarını alması |

### İş sırası

1. Model ve çağrı. Beklenen alanlar modül dokümanındaki tablodan gelir.
2. İçerik tanımı: her rol için kartlar, liste ve kısayollar tek sabitte.
3. Sayı kartı ve ızgara.
4. Ekran. Sayılar ve liste ayrı sağlayıcıdan gelir, biri hata verince diğeri kalır.
5. Kartların açtığı ekranlara süzgeçli adres desteği.
6. Diğer modüllerdeki işlemlerden sonra yenileme.

### Verilecek prompt

```text
docs/modules/dashboard.md dosyasını ve docs/05 "Gezinme" bölümünü oku. E04'ün geçici halini gerçeğiyle değiştir.

- Her rolün kart ve kısayolları tek bir tanım listesinden gelsin: başlık, sayı alanı, gidilecek adres,
  gereken yetki. Ekranda rol için if zinciri kurma.
- Kart dokununca ilgili ekran süzülmüş açılır: "Sonuç bekleyen" -> İhalelerim, Kapalı sekmesi.
- Bekleyen işi 0 olan kart vurgulanmaz.
- Ürünü olmayan firma, liste yerine ürün ekleme yönlendirmesi görür.
- 360 dp'de kartlar ikişer, 600 dp ve üstünde dörder dizilir.

TESTLER: test/widget/ana_sayfa_test.dart
- Dört rol, yetkisi kapatılmış kısayol, ürünsüz firma, sayılar hata verirken listenin görünmesi.
test/backend/rapor_test.dart içine: bir kurum diğer kurumun sayısını almaz, yönetici özetinde teklif sayısı yok.
```

### Kontrol

```
flutter test test/widget/ana_sayfa_test.dart
flutter test
flutter test test/backend/rapor_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Bütün yerel testler de çalıştırılır, çünkü yenileme çağrısı dört eski sağlayıcıya eklendi. Emülatörde dört hesapla her karta dokunulur, açılan ekran modül dokümanındaki "Açılan ekran" sütunuyla karşılaştırılır.

### Kabul ölçütleri

- [ ] Dört hesapla girilip her kartın doğru ekrana gittiği elle denendi.
- [ ] Teklif verdikten sonra ana sayfadaki "bekleyen teklif" sayısı artıyor.
