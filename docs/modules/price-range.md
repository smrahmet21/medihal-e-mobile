# Modül: Teklif Aralığı

Prompt: [prompts/price-range.md](../prompts/price-range.md) | İşlev: F15 | Ekran: E21 içindeki `AralikKarti`

## Amaç ve kapsam

Firma "Bu istek için ne kadar teklif vermeliyim?" sorusuna yanıt bulur. Hesap geçmiş ihalelere dayanır, yapay zekâ kullanılmaz. Sonuç aynı veride hep aynı ve açıklanabilir olmalıdır.

## Veri

Kaynak tablolar: `ihale`, `teklif`. Yeni tablo yoktur, aralık kaydedilmez.

| Model | Alanlar |
|---|---|
| `TeklifAraligi` | altKurus, ortaKurus, ustKurus (birim fiyat), teklifSayisi |

Toplamlar uygulamada miktarla çarpılarak bulunur.

## Ekran

`AralikKarti` üç değeri yan yana gösterir. Her birinde toplam tutar büyük, birim fiyat altında küçüktür.

- Altındaki metin: "Cerrahi eldiven için son 12 ayda kapanan ihalelerdeki 6 teklife göre hesaplandı. Bu bir öneridir, farklı bir fiyat verebilirsiniz."
- Veri azsa: "Bu ürün için yeterli geçmiş teklif yok." Sayı gösterilmez.
- Fiyat aralığın dışındaysa form uyarır ama göndermeye izin verir: "Fiyatınız önerilen aralığın altında."
- Aralık yüklenemezse form çalışmaya devam eder, kart kendi hatasını gösterir.

## İş kuralları

G17 ([02](../02-functional-requirements.md)):

1. Aynı ürün türünün son 12 ayda kapanmış, iptal edilmemiş ihaleleri alınır. Bugün kapanan ihale dahil değildir, çünkü hâlâ açıktır.
2. Birim fiyatlar sıralanır, %25, %50 ve %75 sırasındaki fiyatlar alınır.
3. 5 teklif ve 3 farklı firma yoksa sonuç boştur.

Açık ihalelerin teklifleri hesaba girmez. Girseydi firma, aralıktaki değişimden rakibinin fiyatını tahmin edebilirdi. En düşük ve en yüksek fiyat yerine %25 ve %75 alınır, tek bir uç teklif aralığı bozmaz.

## Backend

`rpc('teklif_araligi', {'p_ihale_id': id})`. Firma başka firmaların tekliflerini okuyamadığı için hesap veritabanı fonksiyonunda yapılır. Fonksiyon yalnızca üç fiyat ve teklif sayısı döndürür, firma ve ihale adı döndürmez.

## Yetki

`teklif.ver` yetkisi ve ihalenin kategorisinde ürünü olan firma. Kurum, denetçi ve yönetici göremez.

## Test senaryoları

- 40, 42, 45, 48, 50, 55, 60 TL için alt 42, orta 48, üst 55 çıkar.
- 60 TL yerine 6.000 TL yazılırsa üst sınır değişmez.
- 4 teklifte sonuç boş, 3 firmadan 5 teklifte dolu, 2 firmadan 5 teklifte boştur.
- Açık ihaleye verilen teklif aralığı değiştirmez. İptal edilen ihale, başka ürün ve 12 aydan eski ihale hesaba girmez.
- Kategoride ürünü olmayan firmaya sonuç dönmez.
- Kart; aralık varken, yokken ve hata olduğunda doğru görünür.
