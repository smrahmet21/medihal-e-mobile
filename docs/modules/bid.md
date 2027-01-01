# Modül: Kapalı Teklif

Prompt: [prompts/bid.md](../prompts/bid.md) | İşlevler: F14, F16, F17 | Ekranlar: E17, E18, E21, E22, E23

Projenin ana özelliği.

## Amaç ve kapsam

Firma açık ihaleye teklif verir, değiştirir ve geri çeker. İhale kapanınca kurum teklifleri karşılaştırır ve kazananı seçer. Son tarihe kadar tutarı firmanın kendisinden başka kimse göremez.

## Veri

Tablolar: `teklif`, `teklif_sart_yaniti`, `ihale_sonucu`. Okuma `teklif_ozeti` görünümünden yapılır.

| Model | Alanlar |
|---|---|
| `Teklif` | id, ihaleId, ihaleBasligi, ihaleDurumu, sonTarih, kurumAdi, firmaId, firmaAdi, urunId, urunAdi, birimFiyatKurus, miktar, birim, toplamKurus, teslimGunu, aciklama, sonuc, verildi, guncellendi |
| `SartYaniti` | sartId, sira, sartMetni, karsiliyor, aciklama |
| `GelenTeklif` | Teklif, şart sayısı ve karşılanan şart sayısı |
| `TeklifSonucu` | enum: bekliyor "Sonuç bekleniyor", kazandi "Kazandı", kaybetti "Kazanamadı" |
| `IhaleSonucu` | ihaleId, teklifId, gerekce, secildi |

## Ekranlar

### E21 Teklif Formu

- Üstte ihalenin özeti: ürün, miktar, son tarih.
- `AralikKarti` ile önerilen aralık ([price-range](price-range.md)).
- Alanlar: hangi ürünle (firmanın bu kategorideki ürünleri), birim fiyat, teslim süresi, açıklama.
- Her şart için Karşılıyor veya Karşılamıyor seçimi ve isteğe bağlı açıklama.
- Fiyat yazıldıkça toplam tutar hesaplanır: `5.000 çift × 48,50 TL = 242.500,00 TL`.
- Altta: "Teklifinizi diğer firmalar hiçbir zaman, kurum ise 4 Ocak 2027 günü bitene kadar göremez."
- Daha önce teklif verildiyse form dolu açılır, düğme "Teklifi güncelle" olur ve Geri çek seçeneği çıkar.

### E22 Tekliflerim

- Firmanın teklifleri, sekmelerle: Bekleyen, Kazanan, Kazanamayan.
- Kartta ihale başlığı, kurum, birim fiyat, toplam, son tarih, sonuç.
- İptal edilen ihalenin teklifi "İhale iptal edildi" etiketiyle Bekleyen sekmesinde kalır.

### E17 Gelen Teklifler

- Kurum ve denetçi için, yalnızca ihale kapanınca açılır. Açıkken "Teklifler 5 Ocak 2027 günü açılacak." yazar. İptal edildiyse "İhale iptal edildiği için teklifler açılmaz." yazar.
- Teklif gelmeden kapandıysa "Bu ihaleye teklif verilmedi.", başka kurum açtıysa "Teklifleri yalnızca ihaleyi açan kurum görebilir." yazar.
- Teklifler birim fiyata göre artan sıradadır. Kartta firma, birim fiyat, toplam, teslim süresi ve "4 şarttan 3'ünü karşılıyor".
- Sıralama teslim süresine çevrilebilir. En düşük fiyat etiketlidir.
- Kazanan seçildiyse kartı işaretlidir, gerekçe üstte görünür.
- Kurum için altta Kazananı seç düğmesi. Denetçide yoktur.

### E23 Teklif Detayı

- Bütün alanlar, şart yanıtları ve verilme ile güncellenme zamanı.
- Sahibi için ihale açıkken Düzenle ve Geri çek düğmeleri.
- Görme hakkı olmayan kişiye "Teklif bulunamadı." yazar. "Yetkiniz yok" denmez, çünkü bu teklifin var olduğunu belli eder.

### E18 Kazanan Seçimi

- Teklifler arasından biri seçilir, gerekçe yazılır (10-500 karakter).
- Onay penceresi firma adını ve "Bu seçim değiştirilemez." cümlesini gösterir.
- Seçimden sonra E17'ye dönülür, E06'dan gelindiyse de E17 açılır.
- Teklif yoksa veya kazanan seçildiyse form açılmaz: "Bu ihale için kazanan seçilemez."

## İş kuralları

G10-G16, G19, G23, G25 ([02](../02-functional-requirements.md)).

## Backend

| İşlem | Çağrı |
|---|---|
| Teklif verme ve değiştirme | `rpc('teklif_ver')` |
| Geri çekme | `rpc('teklif_geri_cek')` |
| Tekliflerim | `teklif_ozeti`, `firma_id` ile |
| Gelen teklifler | `teklif_ozeti`, `ihale_id` ile |
| Detay | `teklif_ozeti` ve `teklif_sart_yaniti` |
| Kazanan seçme | `rpc('kazanan_sec')` |
| Sonuç ve gerekçe | `ihale_sonucu` |

`teklif_ver` ve `kazanan_sec` adımları [04](../04-database-design.md) dosyasındadır.

## Yetki

- Yazma `teklif.ver` ve `kazanan.sec`, okuma satır güvenliği ile. Uygulama listeyi kendisi süzerek gizlilik sağlamaz.
- Repository, gelen veride başka firmanın teklifini görürse bu bir güvenlik hatasıdır, süzülüp geçilmez.

## Hata ve doğrulama

- Fiyat `paraOku` ile kuruşa çevrilir: `48,50` ve `48.5` 4850 olur. `1.250,00`, `48,505`, `-5` ve boş metin reddedilir. Biçim mesajı: "Tutarı 48,50 biçiminde yazın, binlik ayırıcı kullanmayın."
- Teslim süresi 1-365.
- Yanıtlanmamış şart varsa form gönderilmez ve o şarta kaydırılır.
- Form açıkken ihale kapanırsa: "Teklif yalnızca ihale açıkken verilebilir, değiştirilebilir veya geri çekilebilir."

## Diğer modüllerle ilişki

- Teklif için ürün gerekir ([product-catalog](product-catalog.md)).
- Kazanan seçilince her firmaya kendi sonucu bildirilir ([notification](notification.md)).
- Teklif kayıtları ihale kapanınca işlem kayıtlarında görünür ([reporting](reporting.md)).

## Test senaryoları

Kurallar:

- Fiyat 1 kuruş ve 10.000.000 TL kabul edilir, 0 ve bir kuruş fazlası reddedilir.
- Kategoride ürünü olmayan firma, başka firmanın ürünü ve yakında, kapalı veya iptal ihale reddedilir.
- İkinci gönderim yeni satır açmaz, var olanı değiştirir.
- Eksik veya başka ihaleye ait şart yanıtı reddedilir.

Gizlilik, en önemli testler:

- Rakip firma teklifi tablodan, görünümden ve kimliğiyle okuyunca sıfır satır alır.
- Rakip firma `teklif_sayisi` çağırınca reddedilir.
- Kurum açık ihalede sıfır satır, kapanınca bütün teklifleri görür. Başka kurum hiçbir zaman göremez.
- İptal edilen ihalenin teklifleri, son tarih geçse de kuruma ve denetçiye görünmez.
- Yönetici kapanmış ihalede de sıfır satır alır.

Kazanan:

- Açık ihalede ve ikinci kez kazanan seçilemez. Başka ihalenin teklifi seçilemez.
- Kaybeden firmanın bildiriminde kazananın adı ve fiyatı yoktur.
