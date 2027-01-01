# Modül: Ana Sayfa

Prompt: [prompts/dashboard.md](../prompts/dashboard.md) | İşlev: F20 | Ekran: E04

## Amaç ve kapsam

Kullanıcı uygulamayı açınca kendisini bekleyen işi görür. İçerik role göre değişir, sayılar tek istekle gelir.

## Veri

Kaynak: `ana_sayfa_ozeti()` fonksiyonu ve `ihale_ozeti` görünümü. Yeni tablo yoktur.

| Model | Alanlar |
|---|---|
| `AnaSayfaOzeti` | rol ve o role ait sayılar |

Fonksiyonun döndürdüğü sayılar:

| Rol | Alanlar |
|---|---|
| Kurum | `acik_ihale`, `yakinda`, `sonuc_bekleyen` (kapanmış, kazananı seçilmemiş), `yanitsiz_soru` |
| Firma | `alanimda_acik` (kategorilerimde açık ve teklif vermediğim), `bekleyen_teklif`, `kazanilan`, `takip_son_3_gun` |
| Yönetici | `onay_bekleyen`, `kurum_sayisi`, `firma_sayisi`, `acik_ihale` |
| Denetçi | `acik_ihale`, `son_30_gunde_kapanan`, `sonuc_bekleyen`, `bugunku_kayit` |

## Ekran

### E04 Ana Sayfa

- Üstte kullanıcının ve kuruluşunun adı.
- Dört sayı kartı. Dokununca ilgili ekran, ilgili süzgeçle açılır. Kullanıcıdan iş bekleyen sayı ilk karttadır, 0 değilse vurgulanır. Denetçi hiçbir şeyi değiştiremediği için kartı vurgulanmaz.

| Kartın rolü | Kart | Alan | Açılan ekran |
|---|---|---|---|
| Kurum | Sonuç bekleyen ihale | `sonuc_bekleyen` | İhalelerim, Kapalı |
| Kurum | Yanıtsız soru | `yanitsiz_soru` | İhalelerim, Açık |
| Kurum | Açık ihale | `acik_ihale` | İhalelerim, Açık |
| Kurum | Yakında açılacak ihale | `yakinda` | İhalelerim, Yakında |
| Firma | Teklif verebileceğiniz ihale | `alanimda_acik` | İhaleler, Açık |
| Firma | Bekleyen teklif | `bekleyen_teklif` | Tekliflerim, Bekleyen |
| Firma | Kazanan teklif | `kazanilan` | Tekliflerim, Kazanan |
| Firma | Takip ettiğiniz, son 3 gün | `takip_son_3_gun` | Takip ettiklerim |
| Yönetici | Onay bekleyen hesap | `onay_bekleyen` | Kullanıcılar, Onay bekleyen |
| Yönetici | Kurum | `kurum_sayisi` | Kullanıcılar, Onaylı, Kurum |
| Yönetici | Firma | `firma_sayisi` | Kullanıcılar, Onaylı, Firma |
| Yönetici | Açık ihale | `acik_ihale` | İhaleler, Açık |
| Denetçi | Açık ihale | `acik_ihale` | İhaleler, Açık |
| Denetçi | Son 30 günde kapanan ihale | `son_30_gunde_kapanan` | İhaleler, Kapalı |
| Denetçi | Sonuç bekleyen ihale | `sonuc_bekleyen` | İhaleler, Kapalı |
| Denetçi | Bugünkü işlem kaydı | `bugunku_kayit` | İşlem Kayıtları |

- Role göre bir ihale listesi (en çok 5) ve Tümünü gör bağlantısı:

| Rol | Liste | Kısayollar |
|---|---|---|
| Kurum | Sonuç bekleyen ve son tarihi yakın ihalelerim | İhale aç, Firmalar |
| Firma | Alanımdaki açık ihaleler | Ürünlerim, Takip ettiklerim, Firmalar |
| Yönetici | Son açılan ihaleler | Roller ve yetkiler, Kategoriler, Raporlar, İşlem kayıtları |
| Denetçi | Son kapanan ihaleler | İşlem kayıtları, Firmalar |

- Ürünü olmayan firma, listenin yerinde "Alanınızdaki ihaleleri görmek için ürün ekleyin." yazısını görür.
- Aşağı çekince yenilenir. Sayılar yüklenemese de kısayollar çalışır.

## İş kuralları

Yönetici ve denetçi, açık ihalelerin teklif sayısını burada da göremez (G14, G25). Sayılarda yer almaz.

## Backend

`rpc('ana_sayfa_ozeti')` yalnızca çağıranın rolüne ait alanları döndürür. Rol parametre olarak alınmaz, oturumdan bulunur.

## Yetki

Onaylı her hesap. Kart ve kısayollar `yetkilerProvider` ile süzülür: yetkisi kapatılmış modülün kısayolu görünmez.

## Hata ve doğrulama

Sayılar ve liste ayrı yüklenir. Biri hata verirse diğeri görünür.

## Diğer modüllerle ilişki

Bütün modüllere bağlantı verir. Teklif, ihale veya onay işleminden sonra sayılar yenilenir.

## Test senaryoları

- Dört rolün her biri doğru kartları ve kısayolları görür.
- Bir kurum başka kurumun sayılarını almaz.
- Yetkisi kapatılan modülün kısayolu ve kartı kaybolur.
- Ürünsüz firma yönlendirme yazısını görür.
