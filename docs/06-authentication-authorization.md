# 6. Kimlik Doğrulama ve Yetkilendirme

Kimlik doğrulama Supabase Auth ile, yetkilendirme PostgreSQL'in içinde yapılır. Uygulama yalnızca neyin gösterileceğine karar verir. Biri uygulamayı değiştirip isteği elle gönderse bile sonuç değişmez.

## Kimlik doğrulama

### Kayıt (E02)

| Alan | Kural |
|---|---|
| Hesap türü | Kurum, Firma veya Denetçi. Yönetici seçeneği yoktur (G21) |
| Ad soyad | 2-120 karakter |
| Kurum veya firma adı | 2-120 karakter, denetçide sorulmaz |
| Vergi numarası | 10 rakam, denetçide sorulmaz |
| Şehir | Listeden, denetçide sorulmaz |
| E-posta | Geçerli biçimde |
| Şifre | En az 8 karakter, iki kez yazılır |

1. Uygulama `signUp` çağırır, diğer alanları `data` içinde gönderir.
2. Veritabanı tetikleyicisi `profil` ve `kurum` ya da `firma` satırını oluşturur. Durum `beklemede` olur.
3. Kullanıcı Hesap Durumu ekranını görür, yönetici onaylayınca uygulamaya girer.

Tetikleyici, gönderilen role güvenmez. `kurum`, `firma`, `denetci` dışındaki değer kaydı durdurur.

Tetikleyicinin hatası uygulamaya genel bir mesajla gelir, ayrıntısı görünmez. Bu yüzden alanlar önce formda kontrol edilir. Kayıt yine de başarısız olursa şu yazılır: "Kayıt tamamlanamadı. Bu e-posta veya vergi numarasıyla bir hesap olabilir."

### Giriş ve oturum (E01)

- `signInWithPassword` kullanılır. Hatalı girişte "E-posta veya şifre yanlış." yazar, hangisinin yanlış olduğu söylenmez.
- Şifreyi yalnızca Supabase Auth saklar, özetlenmiş olarak. Uygulama şifreyi kaydetmez ve loga yazmaz.
- Oturum anahtarını `supabase_flutter` cihazda saklar ve yeniler. Uygulama kapanıp açılınca oturum sürer.
- Çıkışta oturum silinir ve bütün sağlayıcılar sıfırlanır. Böylece sonraki kullanıcı öncekinin verisini görmez.

### E-posta doğrulama neden kapalı?

Supabase'in hazır e-posta sunucusu yalnızca proje ekibine, saatte 2 mesaj gönderir. Öğrenci projesinde kayıt olan kişiye mesaj ulaşmaz. Bunun yerine her hesabı yönetici onaylar. Aynı nedenle "şifremi unuttum" yoktur, giriş yapmış kullanıcı şifresini E14'te değiştirir.

### Hesap Durumu (E03)

| Durum | Ekranda yazan |
|---|---|
| beklemede | "Hesabınız yönetici onayı bekliyor." ve Yenile, Çıkış yap düğmeleri |
| askida | "Hesabınız askıya alındı." ile varsa yöneticinin yazdığı neden ve Çıkış yap düğmesi |

## Yetkiler

Yetkiler `yetki` ve `rol_yetki` tablolarındadır. Yönetici E27'de bir yetkiyi kapatınca değişiklik hemen geçerli olur, çünkü her sorgu `ozel.yetkim_var()` ile tabloya bakar.

| Yetki | Anlamı | Yönetici | Kurum | Firma | Denetçi |
|---|---|---|---|---|---|
| `ihale.oku` | İhaleleri ve soruları görme | Var | Var | Var | Var |
| `ihale.yaz` | Kendi ihalesini açma, düzenleme, silme, iptal | | Var | | |
| `soru.sor` | İhaleye soru sorma | | | Var | |
| `soru.yanitla` | Kendi ihalesindeki soruyu yanıtlama | | Var | | |
| `teklif.ver` | Teklif verme, değiştirme, geri çekme | | | Var | |
| `teklif.incele` | Kapanmış ihalenin tekliflerini görme | | Var | | Var |
| `kazanan.sec` | Kendi ihalesinin kazananını seçme | | Var | | |
| `urun.yaz` | Kendi ürünlerini yönetme | | | Var | |
| `takip.yaz` | İhaleyi takip etme | | | Var | |
| `firma.oku` | Firmaları ve ürünlerini görme | Var | Var | Var | Var |
| `kullanici.yonet` | Hesapları görme, onaylama, askıya alma | Var | | | |
| `rol.yonet` | Rol yetkilerini ve yönetici atamasını değiştirme | Var | | | |
| `kategori.yonet` | Kategori ve ürün türü yönetme | Var | | | |
| `kayit.oku` | İşlem kayıtlarını görme | Var | | | Var |
| `rapor.oku` | Raporları görme | Var | | | Var |

Yetki tek başına yetmez, sahiplik ve durum da aranır. Teklif okumada iki engel vardır: `rol_yetkisi_degistir`, yöneticiye `teklif.incele` verilmesini reddeder. Bu yetki tabloya başka yoldan yazılsa bile `teklif_inceleyebilir` ayrıca "ihalenin kurumu veya denetçi mi?" diye bakar (G22, G25).

## Tablo bazında işlem yetkisi

C ekleme, R okuma, U güncelleme, D silme. "Fn" işlemin yalnızca veritabanı fonksiyonuyla yapıldığını gösterir. Boş hücre yetki olmadığını gösterir.

| Tablo | Yönetici | Kurum | Firma | Denetçi |
|---|---|---|---|---|
| rol, yetki | R | R | R | R |
| rol_yetki | R, C ve D (Fn) | R | R | R |
| profil | R hepsi, U (Fn) | R U kendi | R U kendi | R U kendi |
| sehir | R | R | R | R |
| kurum | R | R, U kendi | R | R |
| firma | R | R | R, U kendi | R |
| kategori, urun_turu | C R U | R | R | R |
| urun | R | R | R, C U D kendi | R |
| ihale | R | R, C ve U (Fn), D kendi ve yakında | R | R |
| ihale_sarti | R | R, C U D (Fn) | R | R |
| ihale_sorusu | R (Fn) | R ve U (Fn) | R ve C (Fn) | R (Fn) |
| favori_ihale | | | C R D kendi | |
| teklif | | R kendi ihalesi, kapanınca | R kendi, C U D (Fn) | R kapanınca |
| teklif_sart_yaniti | | Teklifle aynı | Teklifle aynı | Teklifle aynı |
| ihale_sonucu | | R kendi ihalesi, C (Fn) | | R |
| bildirim | R U D kendi | R U D kendi | R U D kendi | R U D kendi |
| bildirim_tercihi | R U kendi | R U kendi | R U kendi | R U kendi |
| islem_kaydi | R | | | R |

## Veritabanı kuralları (`0003_guvenlik.sql`)

Üç kilit birlikte çalışır:

1. **`grant`**: rol tabloya hiç ulaşabilir mi?
2. **Sütun izni**: hangi sütunu değiştirebilir?
3. **Satır güvenliği (RLS)**: hangi satırları görebilir ve değiştirebilir?

Genel kurallar:

- 20 tablonun hepsinde satır güvenliği açıktır.
- `anon` (giriş yapmamış) rolü yalnızca `sehir` tablosunu okur. Kayıt formu buna ihtiyaç duyar.
- `authenticated` rolüne yalnızca aşağıdaki izinler verilir. Fazlası verilmez.
- `service_role` için `grant` ayrıca yazılır, örnek veri ve testler kullanır.

| Tablo | `authenticated` izni | Satır kuralı |
|---|---|---|
| rol, yetki, rol_yetki, sehir | select | Hepsi |
| profil | select; update yalnızca (ad_soyad, telefon) | Kendi satırı. Okumada ayrıca `kullanici.yonet` |
| kurum | select; update yalnızca (sehir_id, adres, tanitim) | Okuma: kendi satırı veya `ihale.oku`. Güncelleme: kendi satırı |
| firma | select; update yalnızca (sehir_id, tanitim) | Okuma: kendi satırı, hesabı onaylı firmalar için `firma.oku`, hepsi için `kullanici.yonet`. Güncelleme: kendi satırı |
| kategori, urun_turu | select, insert, update | Okuma: `ihale.oku`. Yazma: `kategori.yonet` |
| urun | select, insert, update, delete | Okuma: `firma.oku` ve firmasını görebilmek. Yazma: `firma_id = firmam()` ve `urun.yaz` |
| ihale | select, delete | Okuma: `ihale.oku`. Silme: `kurum_id = kurumum()`, `ihale.yaz` ve durum `yakinda` |
| ihale_sarti | select | `ihale.oku` |
| ihale_sorusu | yok | Yalnızca fonksiyonlar |
| favori_ihale | select, insert, delete | Kendi satırı ve `takip.yaz` |
| teklif | select | `firma_id = firmam()` veya `teklif_inceleyebilir(ihale_id)` |
| teklif_sart_yaniti | select | Bağlı olduğu teklif görünüyorsa |
| ihale_sonucu | select | `teklif_inceleyebilir(ihale_id)` |
| bildirim | select, delete; update yalnızca (okundu) | Kendi satırı |
| bildirim_tercihi | select, update | Kendi satırı |
| islem_kaydi | select | `kayit.oku` ve kayıt `teklif.` ile başlıyorsa ihale kapalı |

Sütun izni önemlidir. Kullanıcı kendi `profil` satırını güncelleyebildiği için, izin bütün sütunları kapsasaydı `rol_kodu` alanını `yonetici` yapabilirdi. Kurum ve firma adı da değişmez, çünkü yönetici hesabı o ada bakarak onaylar.

### Örnek: teklif kuralı

```sql
create policy teklif_oku on public.teklif
for select to authenticated
using (
  firma_id = (select ozel.firmam())
  or ozel.teklif_inceleyebilir(ihale_id)
);
```

### Örnek: yetki kontrolü

```sql
create function ozel.yetkim_var(p_yetki text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.profil p
    join public.rol_yetki ry on ry.rol_kodu = p.rol_kodu
    where p.id = (select auth.uid())
      and p.durum = 'onayli'
      and ry.yetki_kodu = p_yetki
  );
$$;
```

Hesap askıya alınınca oturum anahtarı bir süre daha geçerlidir ama bu fonksiyon `false` döndürdüğü için hiçbir veriye ulaşılamaz (G20).

## Uygulamadaki kontroller

- `core/router.dart` içindeki `yonlendir(oturum, yol)` fonksiyonu her geçişte çalışır: oturumu olmayan E01'e, onaysız hesap E03'e, yetkisi olmayan Ana Sayfa'ya gider.
- Her adresin istediği yetki tek bir tabloda durur. Ekranlara dağıtılmaz.
- Düğmeler `yetkilerProvider` içindeki yetkiye göre gösterilir.

## Gizli bilgiler

- Publishable anahtar uygulamanın içindedir ve gizli değildir. Güvenlik ona değil, yukarıdaki kurallara dayanır.
- Secret anahtar `lib/` içinde, repoda ve APK'da bulunmaz.
- Bütün istekler HTTPS ile gider.

## Yetki testleri

`test/backend/` gerçek Supabase projesinde, uygulamayı kullanmadan dener:

- Rakip firma, teklifi kimliğiyle, listeyle ve görünümle okuyamaz.
- Kurum açık ihalede tutarı göremez, kapanınca görür. İptal edilen ihalede hiç göremez.
- Yönetici kapanmış ihalede de tutarı göremez. `teklif.incele` satırı test anahtarıyla tabloya eklense de göremez.
- Firma kendi `rol_kodu` ve `durum` alanını değiştiremez.
- `teklif`, `ihale_sonucu` ve `islem_kaydi` tablolarına doğrudan yazılamaz.
- Beklemedeki ve askıdaki hesap ihale listesini boş görür.
- Kayıtta `yonetici` rolü gönderilirse hesap oluşmaz.
- Giriş yapmamış istek yalnızca şehirleri okur.
