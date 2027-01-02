# Prompt: Bildirim

| | |
|---|---|
| Faz | 8 |
| Ön koşul | [tender](tender.md), [bid](bid.md) |
| Gereksinim | F19 / G14, G16, K6 |
| Modül | [notification](../modules/notification.md) |
| Üretilen | `supabase/migrations/0008_canli_bildirim.sql`, `models/bildirim.dart`, `repositories/bildirim_repository.dart`, `services/bildirim_akisi_service.dart`, `providers/bildirim_provider.dart`, `screens/bildirim/bildirimler_screen.dart` |

## Bağlam

1. **Amaç ve kapsam:** Uygulama içi bildirim listesi, zildeki sayı ve canlı güncelleme. Uygulama kapalıyken bildirim göndermek kapsam dışıdır.
2. **Veri modelleri:** `Bildirim` (id, ihaleId, tur, metin, okundu, olusturuldu), `BildirimTercihi`.
3. **Tablolar:** `bildirim`, `bildirim_tercihi`. Satırlar `0004_islemler.sql` içinde üretiliyor.
4. **Ekranlar:** E10 ve bütün sekmelerdeki zil. Tercihler E13'te yazıldı.
5. **İşlemler ve iş kuralları:** Kime ne gideceği modül dokümanındaki tabloda. Metinde fiyat, rakip adı ve teklif sayısı yoktur.
6. **Backend iletişimi:** Liste ve `okundu` güncelleme tabloyla, canlı akış Realtime `insert` olayıyla.
7. **Yetki:** Kendi satırı. Yalnızca `okundu` sütunu değişir.
8. **Hata ve doğrulama:** Akış koparsa liste elle yenilenir, uygulama çalışmaya devam eder.
9. **Diğer modüller:** İhale, teklif, soru ve hesap işlemleri bildirim üretir.
10. **Test senaryoları:** Modül dokümanının son bölümü.
11. **Kod standartları:** [common-rules](common-rules.md).

## Adım 1: Liste ve zil

**Bitince:** Kullanıcı bildirimlerini okur, okundu yapar ve siler. Zil okunmamış sayısını gösterir.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `lib/models/bildirim.dart` | Yeni | `Bildirim`, `BildirimTuru`. Bilinmeyen tür listeyi bozmaz |
| `lib/repositories/bildirim_repository.dart` | Yeni | `bildirimler`, `okunmamisSayisi`, `okunduYap`, `hepsiniOkunduYap`, `sil` |
| `lib/providers/bildirim_provider.dart` | Yeni | `bildirimlerProvider`, `okunmamisBildirimProvider` |
| `lib/screens/bildirim/bildirimler_screen.dart` | Yeni | E10 |
| `lib/widgets/uygulama_iskeleti.dart` | Genişler | Zildeki gerçek sayı, 9'dan çoksa "9+" |
| `lib/core/router.dart` | Genişler | E10 |
| `test/birim/modeller_test.dart` | Genişler | `Bildirim.fromJson`, bilinmeyen tür |
| `test/widget/bildirim_test.dart` | Yeni | Liste, okundu, silme, zil |

### İş sırası

1. Model. Tür adı tanınmazsa genel türe düşer.
2. Repository. Sayı, satırlar indirilmeden istenir.
3. Liste sağlayıcısı, ortak `SayfaliNotifier` üstüne.
4. Ekran: okunmamış görünümü, dokunma, kaydırarak silme, menüdeki aynı işlem.
5. Zil.

### Verilecek prompt

```text
docs/modules/notification.md dosyasını oku. Modeli, repository'yi, sağlayıcıları, E10 ekranını ve zilin
sayısını yaz.

- 30'ar yüklenir. Okunmamış sayısı ayrı ve hafif bir sorguyla (yalnızca sayı) gelir.
- Dokununca önce ihale açılır, okundu işareti arkada gider. Hata olursa kullanıcı engellenmez.
- Bilinmeyen tür gelirse genel simgeyle gösterilir, liste bozulmaz.
- Yana kaydırarak silmede "Geri al" seçeneği yoktur, onay da istenmez, çünkü bildirimin kaynağı ihalede durur.

TEST: üç durum, okunmamış görünümü, 9+ gösterimi, hepsini okundu yapma.
```

### Kontrol

```
flutter test test/birim/modeller_test.dart test/widget/bildirim_test.dart
```

Emülatörde `firma1` ile bir bildirime dokunulur: ihale hemen açılır, geri dönünce bildirim okunmuş ve zildeki sayı bir azalmıştır. Uçak modunda silinen bildirim yerine döner.

### Kabul ölçütleri

- [ ] Yeni ihale bildirimi doğru ihaleyi açıyor.
- [ ] Zildeki sayı okundukça azalıyor.

## Adım 2: Canlı akış

**Bitince:** Uygulama açıkken bildirim kendiliğinden gelir ve zil artar.

### Çıktılar

| Dosya | Durum | İçindekiler |
|---|---|---|
| `supabase/migrations/0008_canli_bildirim.sql` | Yeni | `bildirim` tablosunu canlı yayına ekleyen tek satır |
| `lib/services/bildirim_akisi_service.dart` | Yeni | `eklenenler(...)`: kendine ait yeni satırların akışı |
| `lib/repositories/bildirim_repository.dart` | Genişler | `yeniler(profilId)`: akıştaki satırı modele çevirir |
| `lib/providers/bildirim_provider.dart` | Genişler | `sonBildirimProvider`: oturumla başlar, çıkışta kapanır |
| `lib/uygulama.dart` | Genişler | Hangi ekranda olunursa olunsun altta kısa mesaj |
| `test/widget/bildirim_test.dart` | Genişler | Akış gelince zil, liste ve açık ekran |
| `test/backend/bildirim_test.dart` | Yeni | Kime ne gider, canlı akış, başkasının bildirimi |

```mermaid
sequenceDiagram
    participant K as Kurum
    participant V as Veritabanı
    participant R as Realtime
    participant F as Firmanın uygulaması
    K->>V: ihale_kaydet
    V->>V: İlgili firmalara bildirim satırı
    V->>R: Yeni satır
    R->>F: Yalnızca kendi satırı
    F->>F: Zil artar, liste yenilenir, kısa mesaj çıkar
```

### İş sırası

1. SQL dosyası, önce test projesinde.
2. Akış servisi. Kanal açıldıktan sonra dinlemenin hazır olduğunu bildiren olay beklenir, o anda liste bir kez daha okunur.
3. Sağlayıcı: kullanıcı değişince eski kanal kapanır.
4. Altta çıkan kısa mesaj.
5. Backend testi, iki firmayla.

### Verilecek prompt

```text
docs/modules/notification.md "Backend" bölümünü oku.

- 0008_canli_bildirim.sql: bildirim tablosunu supabase_realtime yayınına ekle.
- bildirim_akisi_service.dart: oturum açılınca kendi profil_id'sine süzülmüş insert olayını dinle,
  çıkışta kanalı kapat. Kullanıcı değişince eski kanal açık kalmamalı.
- Olay gelince liste ve sayı yenilenir, ekranda başka sayfa açıksa altta kısa bir uyarı çıkar.
- Uygulama arka plandan dönünce liste yeniden okunur.

TEST: test/backend/bildirim_test.dart: modül dokümanındaki senaryolar. Realtime için bir firma dinlerken
diğer firmaya giden bildirimin gelmediğini de doğrula.
```

### Kontrol

```
flutter test test/widget/bildirim_test.dart
flutter test test/backend/bildirim_test.dart --dart-define-from-file=env/test.json --concurrency=1
```

Yayının açık olduğu SQL Editor'de görülür:

```
select tablename from pg_publication_tables where pubname = 'supabase_realtime';
```

### Kabul ölçütleri

- [ ] İki cihazda (veya emülatör ve telefon) kurum ihale açınca firmanın zili kendiliğinden artıyor.
- [ ] Çıkış yapıp başka hesapla girince önceki hesabın bildirimi gelmiyor.
