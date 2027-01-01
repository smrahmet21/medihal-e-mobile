# Prompt: Bildirim

| | |
|---|---|
| Faz | 8 |
| Ön koşul | [tender](tender.md), [bid](bid.md) |
| Gereksinim | F19 / G14, G16, K6 |
| Modül | [notification](../modules/notification.md) |
| Üretilen | `supabase/migrations/0007_canli_bildirim.sql`, `models/bildirim.dart`, `repositories/bildirim_repository.dart`, `services/bildirim_akisi_service.dart`, `providers/bildirim_provider.dart`, `screens/bildirim/bildirimler_screen.dart` |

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

```text
docs/modules/notification.md dosyasını oku. Modeli, repository'yi, sağlayıcıları, E10 ekranını ve zilin
sayısını yaz.

- 30'ar yüklenir. Okunmamış sayısı ayrı ve hafif bir sorguyla (yalnızca sayı) gelir.
- Dokununca önce ihale açılır, okundu işareti arkada gider. Hata olursa kullanıcı engellenmez.
- Bilinmeyen tür gelirse genel simgeyle gösterilir, liste bozulmaz.
- Yana kaydırarak silmede "Geri al" seçeneği yoktur, onay da istenmez, çünkü bildirimin kaynağı ihalede durur.

TEST: üç durum, okunmamış görünümü, 9+ gösterimi, hepsini okundu yapma.
```

Kabul ölçütleri:

- [ ] Yeni ihale bildirimi doğru ihaleyi açıyor.
- [ ] Zildeki sayı okundukça azalıyor.

## Adım 2: Canlı akış

```text
docs/modules/notification.md "Backend" bölümünü oku.

- 0007_canli_bildirim.sql: bildirim tablosunu supabase_realtime yayınına ekle.
- bildirim_akisi_service.dart: oturum açılınca kendi profil_id'sine süzülmüş insert olayını dinle,
  çıkışta kanalı kapat. Kullanıcı değişince eski kanal açık kalmamalı.
- Olay gelince liste ve sayı yenilenir, ekranda başka sayfa açıksa altta kısa bir uyarı çıkar.
- Uygulama arka plandan dönünce liste yeniden okunur.

TEST: test/backend/bildirim_test.dart: modül dokümanındaki senaryolar. Realtime için bir firma dinlerken
diğer firmaya giden bildirimin gelmediğini de doğrula.
```

Kabul ölçütleri:

- [ ] İki cihazda (veya emülatör ve telefon) kurum ihale açınca firmanın zili kendiliğinden artıyor.
- [ ] Çıkış yapıp başka hesapla girince önceki hesabın bildirimi gelmiyor.
