# Modül: İhale

Prompt: [prompts/tender.md](../prompts/tender.md) | İşlevler: F09, F10, F11, F12 | Ekranlar: E05, E06, E15, E16, E24

## Amaç ve kapsam

Kurum ihale açar, düzenler, siler ve iptal eder. Herkes ihaleleri arar ve inceler. Firma ilgilendiği ihaleyi takip eder.

Teklif verme [bid](bid.md), soru-yanıt [tender-questions](tender-questions.md) modülündedir.

## Veri

Tablolar: `ihale`, `ihale_sarti`, `favori_ihale`. Okuma `ihale_ozeti` görünümünden yapılır.

| Model | Alanlar |
|---|---|
| `Ihale` | id, kurumId, kurumAdi, sehirAdi, kategoriId, kategoriAdi, kategoriRengi, urunTuruId, urunAdi, birim, gorsel, baslik, aciklama, miktar, yayinTarihi, sonTarih, durum, kalanGun, iptalNedeni, takipte |
| `IhaleSarti` | id, sira, metin |
| `IhaleDurumu` | enum: yakinda, acik, kapali, iptal; etiketi ve rengi |
| `IhaleSuzgeci` | kelime, kategoriId, durum, sehirId |
| `IhaleTaslagi` | Formun gönderdiği alanlar: baslik, aciklama, kategoriId, urunTuruId, miktar, yayinTarihi, sonTarih, sartlar |
| `SonucluIhale` | ihale, sonucSecildi. E15'teki "Sonuç bekliyor" etiketi için |
| `IhaleDetayi` | ihale, sartlar, soruSayisi, sonucSecildi, teklifSayisi (yalnızca ihalenin kurumunda), teklifSonucu, uygunUrunVar |
| `TeklifSonucu` | enum: bekliyor, kazandi, kaybetti. Firmanın kendi teklifinin sonucu |

## Ekranlar

### E05 İhaleler

- Üstte arama kutusu, altında süzgeçler: durum (varsayılan Açık), kategori, şehir. Etkin süzgeç sayısı görünür, tek dokunuşla temizlenir.
- Arama, yazma durduktan 400 ms sonra başlar.
- Liste `IhaleKarti` ile gösterilir, açık ihaleler son tarihi yakın olandan başlar.
- 20'şer yüklenir, sona gelince devamı gelir. Aşağı çekince yenilenir.
- Boş durum: "Bu süzgeçlere uyan ihale yok." ve Süzgeçleri temizle düğmesi. Süzgeç seçilmemişse "Şu anda açık ihale yok."

### E06 İhale Detayı

- Ürün görseli, durum ve kategori etiketi, başlık, kurum adı, açıklama.
- Bilgi kutusu: istenen ürün, miktar, yayın tarihi, son tarih, kalan gün.
- Şartlar numaralı liste halinde. İptal edildiyse nedeni üstte kırmızı kutuda.
- Sorular satırı, soru sayısıyla birlikte E07'yi açar.
- Takip düğmesi üst çubuktaki yer imi simgesidir, diğer düğmeler ekranın altında sabit durur.
- Role göre düğmeler:

| Kim? | Durum | Görünen |
|---|---|---|
| Firma, kategoride ürünü var | Açık | Teklif ver veya Teklifimi düzenle, Takip et |
| Firma, kategoride ürünü yok | Açık | "Teklif vermek için bu alanda ürün ekleyin." ve Ürün ekle |
| Firma | Kapalı | Teklif verdiyse kendi sonucu |
| İhalenin kurumu | Yakında | Düzenle, Sil |
| İhalenin kurumu | Açık | "3 teklif verildi", İhaleyi iptal et |
| İhalenin kurumu | Kapalı | Teklifleri gör. Teklif varsa ve seçim yapılmadıysa Kazananı seç |
| Denetçi | Kapalı | Teklifleri gör |

### E15 İhalelerim

- Kurumun kendi ihaleleri, durum sekmeleriyle: Açık, Yakında, Kapalı, İptal.
- Kapalı sekmesinde kazananı seçilmemiş ihaleler üstte ve "Sonuç bekliyor" etiketlidir.
- Sağ altta İhale aç düğmesi.

### E16 İhale Formu

- Alanlar: kategori, istenen ürün (kategoriye göre dolar), miktar ve birimi, başlık, açıklama, yayın tarihi, son tarih, şartlar.
- Şartlar tek tek eklenir, silinir ve sıralanır. En çok 20.
- Yayın tarihi bugünden, son tarih yayın tarihinden önce seçilemez.
- Düzenlemede kategori ve ürün kilitlidir, nedeni yazar: "Firmalara bildirim gittiği için değiştirilemez."
- Kaydedince E06 açılır, geri dönünce form yeniden gelmez.
- Yayınlanmış veya başka kurumun ihalesi için form açılmaz, nedeni yazar.

### E24 Takip Ettiklerim

- Takip edilen ihaleler, son tarihi yakın olandan başlar. Karttan takip bırakılabilir.
- Son 3 günü kalan ve henüz teklif verilmemiş ihalede "Teklif vermediniz" uyarısı.

## İş kuralları

G1-G9, G18, G19 ([02](../02-functional-requirements.md)). Durum sunucudan gelir, uygulama hesaplamaz.

## Backend

| İşlem | Çağrı |
|---|---|
| Listeleme ve arama | `ihale_ozeti` görünümü, `arama_metni` üzerinde `like`, kelime önce `turkceKucult` ile küçültülür ve `%`, `_`, `\` kaçırılır. `*` işaretini API joker sayar ve kaçırmaya izin vermez, bu yüzden "herhangi bir karakter" olarak aranır |
| Detay | `ihale_ozeti` ve `ihale_sarti` |
| Kaydetme | `rpc('ihale_kaydet')` |
| İptal | `rpc('ihale_iptal')` |
| Silme | `ihale` tablosundan `delete().select()` |
| Teklif sayısı | `rpc('teklif_sayisi')`, yalnızca ihalenin kurumu için çağrılır |
| Firmanın kendi sonucu | `teklif_ozeti` görünümünden `ihale_id` ve `sonuc` |
| Kazanan seçildi mi | `ihale_ozeti` ile birlikte okunan `ihale_sonucu` satırı |
| Soru sayısı | `rpc('ihale_sorulari')` sonucunun uzunluğu |
| Takip | `favori_ihale` ekleme ve silme |

## Yetki

Okuma `ihale.oku`, yazma `ihale.yaz` ve sahiplik, takip `takip.yaz`.

## Hata ve doğrulama

- Alan sınırları `core/dogrulama.dart` ile gönderilmeden önce, `ihale_kaydet` ile kayıtta kontrol edilir.
- Form açıkken yayın tarihi gelirse kayıt reddedilir ve mesaj gösterilir, yazılanlar silinmez.
- Silinmiş ihale açılırsa: "Bu ihale artık yok."

## Diğer modüllerle ilişki

- Yeni ihale, kategoride ürünü olan firmalara bildirim üretir ([notification](notification.md)).
- İhale işlemleri işlem kaydına yazılır ([reporting](reporting.md)).
- Kapanmış ihaleler teklif aralığını besler ([price-range](price-range.md)).

## Test senaryoları

- Başlık 2 ve 151 karakterde reddedilir, 3 ve 150'de kabul edilir.
- Miktar 0 ve 1.000.001 reddedilir. Başka kategorinin ürünü reddedilir.
- Yıl 1999 ve 2101 reddedilir. Yayın tarihi dün olan yeni ihale reddedilir.
- Yayın günü ve son gün durum Açık, ertesi gün Kapalı çıkar.
- "ILIK" araması "ılık" yazan ihaleyi, "istanbul" araması "İstanbul" yazan kurumu bulur.
- Açık ihale silinemez ve düzenlenemez. Başka kurum ihaleyi düzenleyemez, silemez, iptal edemez.
- Başlığa `<b>deneme</b>` yazılınca ekranda aynen görünür.
- E05 yükleniyor, hata, boş ve dolu durumlarını doğru gösterir.
- Süzgeç değişince öncekinin geç gelen yanıtı listeye karışmaz. 20'den çok ihalede devamı yüklenir, kayıt tekrarlanmaz.
- Firma, denetçi ve başka kurum için `teklif_sayisi` çağrılmaz.
- Şartlardan biri hatalıysa ihale de kaydedilmez.
