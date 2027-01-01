# Modül: İhale Soruları

Prompt: [prompts/tender-questions.md](../prompts/tender-questions.md) | İşlev: F13 | Ekran: E07

## Amaç ve kapsam

Firma, ihalede anlamadığı noktayı kuruma sorar. Yanıtı herkes görür, böylece hiçbir firma diğerinden fazla bilgi almaz.

## Veri

Tablo: `ihale_sorusu`.

| Model | Alanlar |
|---|---|
| `IhaleSorusu` | id, soru, yanit, soruldu, yanitlandi, benim |

`benim`, soruyu giriş yapan firmanın sorup sormadığını gösterir.

## Ekran

### E07 İhale Soruları

- Sorular yeniden eskiye sıralanır. Yanıtı varsa altında, yoksa "Yanıt bekleniyor" yazar.
- Firma kendi sorusunda "Sizin sorunuz" etiketini görür.
- Firma, ihale açıkken altta Soru sor düğmesini görür. Düğme alttan kısa bir form açar. Üstünde: "Sorunuzu herkes görür, adınız görünmez. Fiyat ve firma bilgisi yazmayın."
- Kurum kendi açık ihalesinde yanıtsız sorunun altında Yanıtla düğmesini görür. Yanıt değiştirilemediği için göndermeden önce sorulur.
- Boş durum: "Henüz soru sorulmadı."

## İş kuralları

- G24: Soru yalnızca ihale açıkken sorulur. Soranın adını kurum dahil kimse göremez. Görseydi hangi firmaların teklif vermeyi düşündüğü anlaşılırdı.
- Yanıt bir kez verilir. Kurum, ihale kapanana kadar yanıtlayabilir.
- Soru ve yanıt silinmez.

## Backend

`rpc('ihale_sorulari')`, `rpc('soru_sor')`, `rpc('soru_yanitla')`. Tabloya doğrudan erişim izni yoktur.

## Yetki

Okuma `ihale.oku`, sorma `soru.sor`, yanıtlama `soru.yanitla` ve ihalenin sahibi olmak.

## Hata ve doğrulama

Soru 10-500, yanıt 1-1000 karakter. İhale açık değilse: "Soru yalnızca ihale açıkken sorulabilir." Ekran açıkken ihale kapandıysa bu mesajdan sonra düğme de kalkar.

## Diğer modüllerle ilişki

Soru kuruma, yanıt soran firmaya bildirilir ([notification](notification.md)). Soru sayısı E06'da görünür ([tender](tender.md)).

## Test senaryoları

- `ihale_sorulari` yanıtında firma kimliği ve adı bulunmaz.
- Hiçbir rol `ihale_sorusu` tablosunu doğrudan okuyamaz.
- Kapalı, yakında ve iptal ihaleye soru sorulamaz.
- Başka kurum soruyu yanıtlayamaz. Yanıtlanmış soru yeniden yanıtlanamaz.
- Kurum yalnızca "yeni soru geldi" bildirimi alır, bildirimde firma adı yoktur.
