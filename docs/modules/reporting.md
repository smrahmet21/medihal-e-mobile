# Modül: Raporlar ve İşlem Kayıtları

Prompt: [prompts/reporting.md](../prompts/reporting.md) | İşlevler: F21, F22 | Ekranlar: E29, E30

## Amaç ve kapsam

Yönetici ve denetçi sistemin genel durumunu görür, kimin ne zaman ne yaptığını izler. İkisi de hiçbir şeyi değiştiremez.

## Veri

Tablolar: `islem_kaydi`. Raporlar `ihale`, `teklif`, `ihale_sonucu`, `kategori` üzerinden hesaplanır.

| Model | Alanlar |
|---|---|
| `RaporOzeti` | toplamIhale, durumaGore, kategoriyeGore, ayaGore, kapananIhale, sonuclananIhale, ortalamaTeklifSayisi |
| `IslemKaydi` | id, yapanAdi, islem, ihaleId, aciklama, zaman |

## Ekranlar

### E30 Raporlar

- Dönem seçimi: son 30 gün, son 6 ay, son 12 ay (varsayılan). Her dönem bugün biter, bugünün tarihi sunucudan gelir. İhale, son tarihine göre döneme girer, bu yüzden süresi devam eden ihale rapora ancak son gününde girer.
- Sayı kartları: toplam ihale ve durumlara dağılımı, sonuçlanan ihale oranı, kapanmış ihale başına ortalama teklif. Kapanan ihale yoksa oran ve ortalama yerine "-" yazar.
- `CubukGrafik` ile kategoriye ve aya göre ihale sayısı. Her çubukta değer yazar. Ay ortasında "son 12 ay" 13 takvim ayına yayılır, hepsi gösterilir.
- Dönemde ihale yoksa: "Bu dönemde ihale yok."

### E29 İşlem Kayıtları

- Yeniden eskiye, 30'ar yüklenir. Satırda zaman, yapan kişi, işlem ve açıklama.
- Süzgeçler: işlem türü ve tarih aralığı.
- İhaleyle ilgili kayda dokununca E06 açılır.

## Kaydedilen işlemler

| Kod | Ne zaman? |
|---|---|
| `ihale.ekle`, `ihale.duzenle`, `ihale.sil`, `ihale.iptal` | İhale işlemleri |
| `teklif.ver`, `teklif.degistir`, `teklif.geri_cek` | Teklif işlemleri |
| `kazanan.sec` | Kazanan seçilince |
| `hesap.onayla`, `hesap.askiya_al`, `hesap.askidan_cikar` | Hesap işlemleri |
| `rol.degistir`, `yetki.ver`, `yetki.kaldir` | Rol işlemleri |
| `kategori.ekle`, `kategori.duzenle`, `urun_turu.ekle`, `urun_turu.duzenle` | Katalog işlemleri |

Soru sorma kaydedilmez, çünkü kayıt soran firmanın adını denetçiye gösterirdi (G24).

## İş kuralları

- G26: Kayıtta fiyat yazmaz. `teklif.` ile başlayan kayıtlar, ihale kapanana kadar listeye gelmez. İhale iptal edildiyse hiç gelmez. Gelseydi açık ihalede kimin teklif verdiği anlaşılırdı.
- Ortalama teklif sayısı yalnızca kapanmış ihalelerden hesaplanır.
- Raporda firma adı ve tutar yoktur.

## Backend

| İşlem | Çağrı |
|---|---|
| Rapor | `rpc('rapor_ozeti', {p_baslangic, p_bitis})` |
| Kayıtlar | `islem_kaydi` tablosu |

Kayıtları tetikleyiciler ve işlem fonksiyonları yazar, uygulama yazmaz.

## Yetki

`rapor.oku` ve `kayit.oku`. `islem_kaydi` tablosunda hiçbir rolün ekleme, güncelleme ve silme izni yoktur.

## Hata ve doğrulama

Başlangıç tarihi bitişten sonraysa fonksiyon reddeder.

## Diğer modüllerle ilişki

Bütün modüllerin işlemleri burada görünür.

## Test senaryoları

- Açık ihaleye teklif verilince denetçi ve yönetici kaydı göremez, ihale kapanınca görür.
- Hiçbir kaydın açıklamasında test teklifinin fiyatı geçmez.
- Yönetici kayıt silemez ve değiştiremez.
- Kurum ve firma raporu ve kayıtları göremez.
- Bilinen veriyle rapor sayıları doğru çıkar.
