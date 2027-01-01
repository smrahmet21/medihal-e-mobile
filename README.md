# MEDİHAL-E Mobil

Hastanelerin ihale açtığı, medikal firmaların kapalı teklif verdiği Flutter uygulaması. Firmalar birbirinin teklifini göremez, geçmiş ihalelere göre hesaplanan bir teklif aralığı önerisi alır. [MEDİHAL-E web uygulamasının](https://github.com/smrahmet21/medihal-e) mobil sürümüdür.

**Durum:** 30 ekranın hepsi çalışıyor: giriş ve kayıt, role göre ana sayfa, ihaleler, kapalı teklif ve kazanan seçimi, ihale soruları, firmalar, ürün yönetimi, canlı bildirim, kullanıcı, rol ve kategori yönetimi, raporlar ve işlem kayıtları. Dört test türü de geçiyor, kurulabilir APK üretildi.

| | |
|---|---|
| Uygulama | Flutter, Dart, hedef platform Android |
| Backend | Supabase: PostgreSQL, kimlik doğrulama, canlı bildirim |
| Tasarım | 20 tablo, 30 ekran, 4 rol |
| Yöntem | PDD (Prompt Driven Development) |

## Dokümanlar

Proje, kod yazılmadan önce hazırlanan dokümanlara göre geliştirilir.

| Doküman | İçerik |
|---|---|
| [Proje tanımı](docs/01-project-overview.md) | Amaç, roller, kapsam |
| [Fonksiyonel gereksinimler](docs/02-functional-requirements.md) | 22 işlev, 26 iş kuralı |
| [Teknik mimari](docs/03-technical-architecture.md) | Teknolojiler, katmanlar, klasörler |
| [Veritabanı tasarımı](docs/04-database-design.md) | Tablolar, ilişkiler, fonksiyonlar |
| [Ekranlar ve arayüz](docs/05-ui-ux-guidelines.md) | Ekran listesi, gezinme, görsel kurallar |
| [Kimlik doğrulama ve yetki](docs/06-authentication-authorization.md) | Roller, yetki matrisi, satır güvenliği |
| [İzlenebilirlik](docs/07-traceability.md) | Gereksinim, prompt, kod ve test eşleşmesi |
| [Modüller](docs/modules) | 11 modülün ayrıntılı gereksinimleri |
| [Prompt'lar](docs/prompts/README.md) | Yapay zekâya verilen komutlar ve kullanım sırası |
| [Prompt günlüğü](docs/prompts/prompt-log.md) | Hangi aşamada ne istendi, ne çıktı |
| [Test rehberi](test/README.md) | Testler nasıl çalışır, neyi doğrular |
