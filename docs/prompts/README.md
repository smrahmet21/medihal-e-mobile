# Prompt'lar

Bu klasör yapay zekâya verilen komutları içerir. Her prompt önceden yazılmış gereksinimlere dayanır, sohbette akla gelen komutla kod üretilmez.

## Kullanım sırası

| Sıra | Prompt | Faz | Üretilen |
|---|---|---|---|
| 0 | [common-rules](common-rules.md) | Hepsi | Her oturumda geçerli kurallar |
| 1 | [project-setup](project-setup.md) | 1 | Flutter projesi, ayarlar, görseller |
| 2 | [database-implementation](database-implementation.md) | 2 | 20 tablo, güvenlik, fonksiyonlar, örnek veri |
| 3 | [app-shell](app-shell.md) | 3 | Tema, gezinme, ortak parçalar, hata yönetimi |
| 4 | [authentication](authentication.md) | 3 | E01-E03, oturum |
| 5 | [product-catalog](product-catalog.md) | 4, 7 | E08, E09, E19, E20, sonra E28 |
| 6 | [profile-settings](profile-settings.md) | 4 | E11-E14 |
| 7 | [tender](tender.md) | 5 | E05, E06, E15, E16, E24 |
| 8 | [bid](bid.md) | 6 | E17, E18, E21-E23 |
| 9 | [price-range](price-range.md) | 6 | Teklif aralığı |
| 10 | [user-management](user-management.md) | 7 | E25, E26 |
| 11 | [role-management](role-management.md) | 7 | E27 |
| 12 | [notification](notification.md) | 8 | E10, canlı bildirim |
| 13 | [dashboard](dashboard.md) | 8 | E04 |
| 14 | [tender-questions](tender-questions.md) | 8 | E07 |
| 15 | [reporting](reporting.md) | 8 | E29, E30 |
| 16 | [testing](testing.md) | 9 | Eksik testler, uçtan uca testler, APK |

## Bir prompt nasıl kullanılır?

```mermaid
flowchart TD
    A[Modül dokümanını oku] --> B[Bağlam bölümünü ve adımın prompt'unu ver]
    B --> C[Kodu incele, analyze ve testleri çalıştır]
    C --> D{Kabul ölçütleri sağlandı mı?}
    D -- Hayır --> E{Neden?}
    E -- Prompt veya doküman eksik --> F[Önce dokümanı düzelt]
    F --> B
    E -- Yapay zekâ uymadı --> G[Hangi kurala uymadığını yazıp yeniden iste]
    G --> C
    D -- Evet --> H[Günlüğe yaz, faz bitince commit at]
```

1. Yeni bir sohbet aç. Claude Code ortak kuralları kendisi okur.
2. Prompt dosyasındaki "Bağlam" bölümünü ve "Adım 1" kutusunu ver. Claude Code'da şunu yazmak yeter: `docs/prompts/bid.md dosyasını oku ve yalnızca Adım 1'i uygula.`
3. Kabul ölçütlerini kendin kontrol et. Yapay zekânın "tamamlandı" demesi yeterli değildir.
4. [prompt-log.md](prompt-log.md) dosyasına satır ekle. Commit, fazın bütün adımları bitince atılır.
5. Sonraki adıma geç.

Elle küçük düzeltme yapılabilir. Aynı hata ikinci kez çıkarsa düzeltme koda değil, [common-rules.md](common-rules.md) dosyasına da yazılır.

## Prompt dosyasının yapısı

Her modül prompt'u aynı düzendedir:

1. **Başlık tablosu:** faz, ön koşul, karşıladığı işlev ve kurallar, üretilen dosyalar.
2. **Bağlam:** ödev duyurusunda istenen 11 başlık.

| No | Başlık |
|---|---|
| 1 | Amaç ve kapsam |
| 2 | Veri modelleri |
| 3 | Tablolar |
| 4 | Ekranlar |
| 5 | İşlemler ve iş kuralları |
| 6 | Backend iletişimi |
| 7 | Yetki |
| 8 | Hata ve doğrulama |
| 9 | Diğer modüller |
| 10 | Test senaryoları |
| 11 | Kod standartları |

3. **Adımlar:** yapay zekâya verilecek metin ve o adımın kabul ölçütleri. Prompt yeniden kullanılabilsin diye ölçütlerin kutuları boş bırakılır, sonuçları günlükte yazar.

Aynı bilgi iki yerde tutulmaz. Kuralın metni `docs/02` dosyasında, ekranın ayrıntısı modül dokümanında durur, prompt bunlara numarayla başvurur.

## Commit mesajı

Her fazın sonunda bir commit atılır. Mesajda prompt'un adı ve adımı yazar, böylece hangi kodun hangi prompt'tan çıktığı geçmişten görülür:

```
Faz 6: Kapalı teklif, teklif aralığı ve kazanan seçimi

[bid adım 1] Teklif Formu
[price-range adım 1] Teklif aralığı kartı

Testler: 791 yerel, 161 backend
```
