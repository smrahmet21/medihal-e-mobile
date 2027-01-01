# 2. Fonksiyonel Gereksinimler

İşlevler `F`, iş kuralları `G`, ekranlar `E` numarasıyla anılır. Prompt'lar, kod yorumları ve testler bu numaraları kullanır. Bir kural değişecekse önce bu dosya değişir.

## İşlevler

| No | İşlev | Kim? | Ekran | Modül |
|---|---|---|---|---|
| F01 | Kayıt olma | Kurum, firma, denetçi | E02 | [06](06-authentication-authorization.md) |
| F02 | Giriş, çıkış, oturumun hatırlanması | Herkes | E01, E13 | [06](06-authentication-authorization.md) |
| F03 | Hesap onayı ve askıya alma | Yönetici | E03, E25, E26 | [user-management](modules/user-management.md) |
| F04 | Şifre değiştirme | Herkes | E14 | [profile-settings](modules/profile-settings.md) |
| F05 | Profil görüntüleme ve düzenleme | Herkes | E11, E12 | [profile-settings](modules/profile-settings.md) |
| F06 | Kategori ve ürün türü yönetimi | Yönetici | E28 | [product-catalog](modules/product-catalog.md) |
| F07 | Ürün ekleme, düzenleme, silme | Firma | E19, E20 | [product-catalog](modules/product-catalog.md) |
| F08 | Firma arama ve inceleme | Herkes | E08, E09 | [product-catalog](modules/product-catalog.md) |
| F09 | İhale arama, süzme, inceleme | Herkes | E05, E06 | [tender](modules/tender.md) |
| F10 | İhale açma, düzenleme, silme | Kurum | E15, E16 | [tender](modules/tender.md) |
| F11 | İhale iptali | Kurum | E06 | [tender](modules/tender.md) |
| F12 | İhaleyi takip etme | Firma | E06, E24 | [tender](modules/tender.md) |
| F13 | Soru sorma ve yanıtlama | Firma, kurum | E07 | [tender-questions](modules/tender-questions.md) |
| F14 | Teklif verme, değiştirme, geri çekme | Firma | E21, E22, E23 | [bid](modules/bid.md) |
| F15 | Teklif aralığı önerisi | Firma | E21 | [price-range](modules/price-range.md) |
| F16 | Gelen teklifleri karşılaştırma | Kurum, denetçi | E17, E23 | [bid](modules/bid.md) |
| F17 | Kazanan seçimi | Kurum | E18 | [bid](modules/bid.md) |
| F18 | Rol ve yetki yönetimi | Yönetici | E26, E27 | [role-management](modules/role-management.md) |
| F19 | Bildirimler ve tercihleri | Herkes | E10, E13 | [notification](modules/notification.md) |
| F20 | Role göre ana sayfa | Herkes | E04 | [dashboard](modules/dashboard.md) |
| F21 | Raporlar | Yönetici, denetçi | E30 | [reporting](modules/reporting.md) |
| F22 | İşlem kayıtları | Yönetici, denetçi | E29 | [reporting](modules/reporting.md) |

"Herkes", onaylanmış ve giriş yapmış bütün kullanıcılar demektir. Giriş yapmayan kişi yalnızca E01 ve E02'yi görür.

## İş kuralları

### Web sürümünden gelenler

Numaraları web projesiyle aynıdır. G3, G4 ve G6 mobile uyarlandı, diğerlerinin anlamı değişmedi.

- **G1:** Başlık, baştaki ve sondaki boşluklar silindikten sonra 3 ile 150 karakter arasında olmalıdır.
- **G2:** Açıklama, baştaki ve sondaki boşluklar silindikten sonra 10 ile 2000 karakter arasında olmalıdır.
- **G3:** Kategori, sistemde tanımlı ve aktif kategorilerden biri olmalıdır.
- **G4:** Yayın tarihi ve son tarih zorunludur.
- **G5:** Son tarih yayın tarihinden önce olamaz, aynı gün olabilir.
- **G6:** Kullanıcının yazdığı metin her yerde düz metin olarak gösterilir, HTML veya bağlantı olarak çalıştırılmaz.
- **G7:** Kabul edilen ihale aramada bulunabilmelidir.
- **G8:** Yayın tarihinin ve son tarihin yılı 2000 ile 2100 arasında olmalıdır.
- **G9:** Miktar 1 ile 1.000.000 arasında tam sayı olmalıdır. İstenen ürün, seçilen kategorinin ürün türlerinden biri olmalıdır.
- **G10:** Yalnızca ihalenin kategorisinde ürünü olan firma teklif verebilir.
- **G11:** Teklif yalnızca ihale açıkken verilir, değiştirilir veya geri çekilir. Yayın günü ve son gün dahildir.
- **G12:** Birim fiyat 0,01 ile 10.000.000 TL arasında olmalı, en fazla iki ondalık basamak içermelidir.
- **G13:** Bir firmanın bir ihalede tek teklifi olur. Yeni gönderim eskisinin yerine geçer.
- **G14:** Firma, başka firmanın teklifini hiçbir zaman göremez. Kaç teklif verildiğini de göremez.
- **G15:** Kurum yalnızca kendi ihalesinin tekliflerini görür. Son tarih geçene kadar tutarları değil, yalnızca teklif sayısını görür.
- **G16:** Kurum, ihale kapandıktan sonra bir kez kazanan seçer, seçim değiştirilemez. Teklif veren her firma yalnızca kendi sonucunu öğrenir.
- **G17:** Teklif aralığı yalnızca son 12 ayda kapanmış ihalelerin tekliflerinden hesaplanır. En az 5 teklif ve 3 farklı firma yoksa aralık gösterilmez.

### Mobilde eklenenler

- **G18:** Yeni ihalenin yayın tarihi bugünden önce olamaz. İhale yalnızca yayın tarihi gelmeden düzenlenir veya silinir. Düzenlemede kategori ve istenen ürün değişmez.
- **G19:** Açık ihale silinemez, kurum onu gerekçe yazarak iptal edebilir. İptal edilen ihaleye teklif verilemez, teklif tutarları kuruma ve denetçiye hiçbir zaman açılmaz ve teklif aralığı hesabına girmez.
- **G20:** Yeni hesap "beklemede" başlar. Yönetici onaylamadan ve askıdayken kullanıcı yalnızca kendi hesap bilgisini görür. Bu durumdaki firma Firmalar listesinde de görünmez, ama verilmiş teklifleri geçerli kalır.
- **G21:** Yönetici hesabı kayıt ekranından açılamaz. Yönetici, denetçiyi yönetici yapabilir ve geri alabilir. Kurum ve firma hesabının rolü değişmez. Kimse kendi rolünü ve durumunu değiştiremez.
- **G22:** Yetkiler role göre veritabanından okunur. Yönetici rolünden `rol.yonet` ve `kullanici.yonet` kaldırılamaz. Hiçbir yetki değişikliği G14, G15, G19 ve G25'i esnetemez.
- **G23:** Firma, ihalenin her şartını "karşılıyor" veya "karşılamıyor" diye yanıtlamadan teklif veremez. "Karşılamıyor" yanıtı teklifi engellemez.
- **G24:** Soru yalnızca ihale açıkken sorulur. Soruyu ve yanıtı ihaleyi gören herkes okur. Soruyu hangi firmanın sorduğunu kurum dahil kimse göremez.
- **G25:** Yönetici hiçbir teklifin tutarını göremez. Denetçi teklifleri yalnızca ihale kapandıktan sonra görür ve hiçbir şeyi değiştiremez.
- **G26:** İhale, teklif, hesap ve yetki işlemleri işlem kaydına yazılır. Kayıt değiştirilemez, silinemez ve içinde fiyat yazmaz. Teklif kayıtları, ihale kapanana kadar kimseye gösterilmez.

## İhale durumları

Durum kaydedilmez, sunucunun Türkiye saatindeki tarihinden hesaplanır. Telefonun saati kullanılmaz, çünkü kullanıcı onu değiştirebilir.

| Durum | Koşul |
|---|---|
| İptal | Kurum iptal etmiş |
| Yakında | Bugün, yayın tarihinden önce |
| Açık | Bugün, yayın tarihi ile son tarih arasında (ikisi de dahil) |
| Kapalı | Bugün, son tarihten sonra |

```mermaid
stateDiagram-v2
    [*] --> Yakında: Kurum ihaleyi kaydeder
    Yakında --> [*]: Kurum siler
    Yakında --> Açık: Yayın tarihi gelir
    Açık --> İptal: Kurum iptal eder
    Açık --> Kapalı: Son tarih geçer
    Kapalı --> [*]: Kurum kazananı seçer
```

## Kim neyi görür?

| Bilgi | Teklifi veren firma | Diğer firmalar | İhaleyi açan kurum | Diğer kurumlar | Denetçi | Yönetici |
|---|---|---|---|---|---|---|
| İhale, şartlar, soru-yanıt | Evet | Evet | Evet | Evet | Evet | Evet |
| Teklif, ihale açıkken | Evet | Hayır | Yalnızca sayısı | Hayır | Hayır | Hayır |
| Teklif, ihale kapanınca | Evet | Hayır | Evet | Hayır | Evet | Hayır |
| Teklif, ihale iptal edilince | Evet | Hayır | Yalnızca sayısı | Hayır | Hayır | Hayır |
| Sonuç | Kendi sonucu | Teklif verdiyse kendi sonucu | Evet | Hayır | Evet | Hayır |
| Teklif aralığı | Evet | Kategoride ürünü varsa | Hayır | Hayır | Hayır | Hayır |

## Kalite gereksinimleri

- **K1:** Veri gösteren her ekran yükleniyor, hata ve boş durumlarını ayrı ayrı gösterir.
- **K2:** Yetki kontrolü veritabanında yapılır. Uygulamada buton gizlemek yalnızca kolaylıktır, güvenlik sayılmaz.
- **K3:** Para, kuruş cinsinden tam sayı olarak saklanır ve hesaplanır. `double` kullanılmaz.
- **K4:** Uygulama 360 dp genişliğindeki telefonda ve tablette taşma olmadan çalışır.
- **K5:** Arayüz ve hata mesajları Türkçedir. Mesaj, kullanıcının ne yapması gerektiğini söyler.
- **K6:** Teklif fiyatı hata mesajına, loga ve bildirime yazılmaz.
- **K7:** Gerçek veri Supabase'den gelir. Sahte veri yalnızca testlerde bulunur.
