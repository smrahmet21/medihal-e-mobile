# Modül: Bildirim

Prompt: [prompts/notification.md](../prompts/notification.md) | İşlev: F19 | Ekranlar: E10, E13 içindeki tercihler

## Amaç ve kapsam

Kullanıcı kendisini ilgilendiren olayları uygulama içinde öğrenir. Uygulama açıkken yeni bildirim anında gelir ve zildeki sayı artar.

Uygulama kapalıyken telefona bildirim düşmez. Bunun için Firebase Cloud Messaging gerekir, kapsam dışıdır.

## Veri

Tablolar: `bildirim`, `bildirim_tercihi`.

| Model | Alanlar |
|---|---|
| `Bildirim` | id, ihaleId, tur, metin, okundu, olusturuldu |
| `BildirimTercihi` | yeniIhale, sonuc, soru |

## Ne zaman, kime?

| Tür | Olay | Alıcı | Metin |
|---|---|---|---|
| `yeni_ihale` | İhale açıldı | Kategoride ürünü olan onaylı firmalar | "Cerrahi Malzeme alanında yeni ihale: Eldiven Alımı" |
| `sonuc` | Kazanan seçildi | Teklif veren her firma, yalnızca kendi sonucu | "Eldiven Alımı: teklifiniz kazandı." veya "Eldiven Alımı: bu ihaleyi kazanamadınız." |
| `soru` | Soru soruldu | İhalenin kurumu | "Eldiven Alımı ihalesine yeni soru geldi." |
| `soru` | Soru yanıtlandı | Soran firma | "Eldiven Alımı: sorunuz yanıtlandı." |
| `iptal` | İhale iptal edildi | Teklif verenler ve takip edenler | "Eldiven Alımı ihalesi iptal edildi." |
| `hesap` | Hesap onaylandı veya askıdan çıktı | Hesabın sahibi | "Hesabınız onaylandı." |

Bildirimler veritabanında üretilir, uygulama başkası adına bildirim yazamaz.

Metinde fiyat, rakip firma adı ve teklif sayısı bulunmaz. İptal metni teklif verenle takip edene aynıdır.

## Ekranlar

### E10 Bildirimler

- Yeniden eskiye sıralı. Okunmamış olan kalın ve noktalıdır. Türe göre simgesi vardır.
- Dokununca okundu olur ve ilgili ihale açılır. Kazanan bildirimi firmayı ihale detayına götürür.
- Yana kaydırınca silinir, silinemezse yerine döner ve nedeni yazar. Ekran okuyucuda aynı işlem "Bildirimi sil" adıyla bulunur. Üstte Hepsini okundu yap.
- Boş durum: "Henüz bildiriminiz yok."

### Zil

Sekme ekranlarının üst çubuğundadır. Okunmamış sayısını gösterir, 9'dan çoksa "9+" yazar.

### E13 içindeki tercihler

Üç açma kapama düğmesi: Yeni ihaleler, İhale sonuçları, Sorular. İptal ve hesap bildirimleri kapatılamaz, altında yazar. Kurum ve denetçiye yalnızca alabilecekleri türler gösterilir.

## Backend

| İşlem | Çağrı |
|---|---|
| Liste | `bildirim`, 30'ar |
| Okundu yapma | `bildirim` güncelleme, yalnızca `okundu` |
| Canlı akış | Realtime, `bildirim` tablosunda `insert` olayı |
| Tercih | `bildirim_tercihi` okuma ve güncelleme |

`bildirim` tablosu `supabase_realtime` yayınına eklenir. Realtime satır güvenliğine uyar, kullanıcı yalnızca kendi satırını alır.

Akış oturum açılınca başlar, çıkışta kapanır. Uygulama arka plandan dönünce ve bağlantı yeniden kurulunca liste yeniden okunur, çünkü o arada gelen olaylar kaçmış olabilir.

Kanalın açılması yetmez: Supabase tablo dinlemesini birkaç saniye sonra hazırlar, aradaki satırlar akıştan gelmez. Liste bu yüzden "dinleme hazır" olayı (`onSystemEvents`) gelince okunur.

Bildirim gelince zil, liste ve ana sayfa yenilenir. Konusu olan ihalenin detayı veya soruları ekranda açıksa o da yenilenir. Bildirimler ekranı açık değilse altta kısa bir mesaj çıkar.

## Yetki

Kullanıcı yalnızca kendi bildirimini okur, okundu yapar ve siler. Metni değiştiremez.

## Hata ve doğrulama

Canlı akış koparsa uygulama çalışmaya devam eder, liste elle yenilenebilir.

## Diğer modüllerle ilişki

[tender](tender.md), [bid](bid.md), [tender-questions](tender-questions.md), [user-management](user-management.md) bildirim üretir.

## Test senaryoları

- İhale açılınca yalnızca o kategoride ürünü olan firmalar bildirim alır. Aynı kategoride iki ürünü olan firma bir bildirim alır.
- Tercihi kapalı firma `yeni_ihale` almaz, `iptal` alır.
- Kaybeden firmanın bildiriminde kazananın adı ve fiyat yoktur.
- Kullanıcı başkasının bildirimini okuyamaz, bildirim ekleyemez, metin değiştiremez.
- Realtime ile bildirim, uygulama yenilenmeden zile yansır.
