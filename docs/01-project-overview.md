# 1. Proje Tanımı

MEDİHAL-E Mobil, hastanelerin ihale açtığı ve medikal firmaların kapalı teklif verdiği bir Flutter uygulamasıdır. [MEDİHAL-E web uygulamasının](https://github.com/smrahmet21/medihal-e) mobil sürümüdür. İş kuralları web ile aynıdır, veritabanı ve arayüz mobil için yeniden tasarlanmıştır.

## Çözdüğü sorun

- Bir firmanın teklif fiyatı son tarihten önce duyulursa ihale adil olmaktan çıkar.
- Firmalar kendi alanlarındaki ihaleleri tek yerden izleyemez.
- Firma, istenen miktar için ne kadar teklif vermesi gerektiğini bilemez.

## Nasıl çözüyor

1. Hastane ihale açar: hangi ürün, kaç adet, hangi şartlarla, hangi tarihe kadar.
2. O alanda ürünü olan firmalar bildirim alır.
3. Firma, geçmiş ihalelerden hesaplanan fiyat aralığını görür ve teklif verir.
4. Son tarih geçene kadar teklifin tutarını firmanın kendisinden başka kimse göremez. Hastane yalnızca kaç teklif geldiğini görür.
5. Son tarih geçince hastane teklifleri karşılaştırır ve kazananı seçer. Her firma yalnızca kendi sonucunu öğrenir.

## Kullanıcı rolleri

| Rol | Kimdir? | Temel işi |
|---|---|---|
| Yönetici | Sistemden sorumlu kişi | Hesapları onaylar, rol yetkilerini ve kategorileri yönetir |
| Kurum | Hastanenin satın alma sorumlusu | İhale açar, teklifleri değerlendirir, kazananı seçer |
| Firma | Medikal ürün satan firma | Ürün ekler, teklif verir |
| Denetçi | İhaleleri dışarıdan inceleyen kişi | Kapanmış ihaleleri, raporları ve işlem kayıtlarını yalnızca görüntüler |

## Web sürümünden farkı

| Konu | Web | Mobil |
|---|---|---|
| Rol | 2 (kurum, firma) | 4, yetkileri veritabanından yönetilir |
| Tablo | 5 | 20 |
| Backend | Java sunucusu ve H2 | Supabase: PostgreSQL, kimlik doğrulama, canlı bildirim |
| Yetki kontrolü | Java servis sınıfları | Veritabanının içinde: satır güvenliği ve fonksiyonlar |
| Teknik şartlar | Tek metin alanı | Madde madde, firma her birini yanıtlar |
| Hesap onayı | Yok | Yönetici onaylar |
| Yeni özellikler | | İhale iptali, soru-yanıt, takip listesi, işlem kaydı, raporlar |

## Kapsam dışı

- Ödeme, fatura ve sözleşme
- Bir ihalede birden çok ürün
- Çevrimdışı çalışma: uygulama internet olmadan veri göstermez
- iOS sürümü: Flutter kodu uygundur ama derlemek için Mac gerekir. Hedef platform Android'dir.

## Dokümanlar

| Dosya | İçinde ne var? |
|---|---|
| [02-functional-requirements.md](02-functional-requirements.md) | İşlevler (F01-F22) ve iş kuralları (G1-G26) |
| [03-technical-architecture.md](03-technical-architecture.md) | Teknolojiler, katmanlar, klasörler |
| [04-database-design.md](04-database-design.md) | 20 tablo, ilişkiler, veritabanı fonksiyonları |
| [05-ui-ux-guidelines.md](05-ui-ux-guidelines.md) | 30 ekran (E01-E30), gezinme, görsel kurallar |
| [06-authentication-authorization.md](06-authentication-authorization.md) | Giriş, roller, yetki matrisi, satır güvenliği |
| [07-traceability.md](07-traceability.md) | Gereksinim, prompt, kod ve test eşleşmesi |
| [modules/](modules) | Her modülün ayrıntılı gereksinimleri |
| [prompts/](prompts/README.md) | Yapay zekâya verilen prompt'lar ve prompt günlüğü |
