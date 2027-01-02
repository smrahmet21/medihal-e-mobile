# Prompt Günlüğü

Yapay zekâya hangi aşamada ne verildiği, ne çıktığı ve neyin elle düzeltildiği. Her adımdan sonra bir satır eklenir, eski satırlar değiştirilmez.

"Sonuç ve düzeltme" sütunu en önemlisidir: yapay zekâ neyi yanlış yaptı, prompt veya doküman nasıl değişti?

| No | Tarih | Faz | Prompt | İstenen | Sonuç ve düzeltme | Commit |
|---|---|---|---|---|---|---|
| 1 | 31.12.2026 | Hazırlık | Serbest prompt, aşağıda | Web projesinin mobil sürümü için plan, gereksinim ve prompt dokümanları | `docs/` ve `plan/` oluşturuldu. Kod yazılmadı. Kurallar web projesinin kodundan ve planından çıkarıldı, G18-G26 yeni eklendi. Paket sürümleri kaynağından kontrol edildi: Flutter 3.50'de `material` ayrı pakete taşınmış, Supabase'de yeni tablolar için `grant` zorunlu olmuş. İkisi de `common-rules.md` dosyasına yazıldı | `dd1b2db` |
| 2 | 31.12.2026 | 1 | [project-setup](project-setup.md) Adım 3 | Görseller | 20 fotoğraf web projesindekilerle birebir aynı. Flutter henüz kurulu olmadığı için Adım 1'den önce yapıldı | `dd1b2db` |
| 3 | 31.12.2026 | 1 | [project-setup](project-setup.md) Adım 1 | Flutter projesi ve paketler | `flutter analyze` temiz, `docs/`, `plan/` ve `.gitignore` değişmedi. Şablon listede olmayan `cupertino_icons` paketini ekledi, elle çıkarıldı ve prompt'a yazıldı. Ön koşuldaki Android Studio gereksizmiş, Android SDK olarak düzeltildi | `dd1b2db` |
| 4 | 01.01.2027 | 1 | [project-setup](project-setup.md) Adım 2 | Ortam ayarları ve başlangıç | Kod Adım 1'den önce yazılmıştı, sonra denetlendi. Uygulama emülatörde açıldı, env dosyası verilmeyince eksik ayarları adıyla söyledi, 4 test geçti. Prompt'taki yerelleştirme uyarısı gereğinden karışıktı, `material_ui` tek başına yettiği için sadeleştirildi. Prompt'ta test istenmemişti, eklendi | `dd1b2db` |
| 5 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 1 | 20 tablo | 20 tablo, 11 dizin. 1999 tarihli ve 0 miktarlı ihale doğru kısıttan reddedildi. Telefon biçimi 04'te değil `profile-settings.md` içinde yazıyordu, oradan alındı | `ce524cd` |
| 6 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 2 | Yardımcılar ve satır güvenliği | 35 kural, izinler 06 ile aynı. `03` dosyasındaki "yeni tablo kendiliğinden açılmaz" bilgisi bu projeler için yanlış çıktı: bütün izinler `anon` rolüne bile veriliyordu. Varsayılan izin de geri alındı, doküman ve prompt düzeltildi | `ce524cd` |
| 7 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 3 | İşlem fonksiyonları ve tetikleyiciler | 13 fonksiyon, 6 tetikleyici. Fonksiyonlar `plpgsql_check` ile denetlendi, bulgu yok. `birim_fiyat` geçen satırlar elle incelendi, hiçbiri mesaj veya kayıt metni değil | `ce524cd` |
| 8 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 4 | Görünümler, özetler, sabit veri | Sayılar ve yetki eşleşmeleri tutuyor. Denetçinin "bugünkü kayıt" sayısı gizlenen teklif kayıtlarını saysaydı açık ihaleye teklif geldiği anlaşılırdı, sayıdan çıkarıldı. E22 kartı son tarihi gösterdiği için `teklif_ozeti` görünümüne `son_tarih` eklendi, doküman güncellendi | `ce524cd` |
| 9 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 5 | Örnek veri ve güvenlik testleri | 40 test geçti. Bozma denemesinde 9 gizlilik testi kaldı, kural geri alınınca geçti. Uygulama projesinde 0003 dosyası numara çakışması yüzünden uygulanmadı ve sonrakiler hatasız geçti, tablolar birkaç dakika açık kaldı. İçinde hesap ve ihale yoktu. Fark edilip tamamlandı, iki proje karşılaştırıldı ve prompt'a uyarı eklendi | `ce524cd` |
| 10 | 01.01.2027 | 3 | [app-shell](app-shell.md) Adım 1 | Para, tarih, form kontrolleri, hata türleri | Listede tek `neden` kontrolü vardı ama iki farklı sınır gerekiyordu (ihale iptali 10-500, askıya alma 5-300), ikiye ayrıldı. Formun ve veritabanının aynı sınır için aynı cümleyi kurduğu testle bağlandı | `440c221` |
| 11 | 01.01.2027 | 3 | [app-shell](app-shell.md) Adım 2 | Tema ve ortak parçalar | Yenilenen liste ekranda kalır ama kullanıcı değişince öncekinin listesi gösterilmez, ikisi ayrı testtir. Gönderme ve hata gösterme işi her formda tekrarlanmasın diye `FormSayfasi` içine alındı, doküman güncellendi | `440c221` |
| 12 | 01.01.2027 | 3 | [app-shell](app-shell.md) Adım 3 | 30 adres, sekmeler, yetki eşleşmesi | Raporlar denetçide sekme, yöneticide ayrı sayfadır. Bu yüzden yönlendirici role göre kurulur, çıkışta önceki kullanıcının sayfaları da kalmaz. Testler beklenen adres ve yetkileri `docs/05` ve `docs/06` tablolarından okur | `440c221` |
| 13 | 01.01.2027 | 3 | [authentication](authentication.md) Adım 1 | Oturum | Emülatörde oturum kapatıp açınca sürdü, uçak modunda çıkış yapılmış sayılmadı. Supabase isteklerinde süre sınırı olmadığı görüldü, 10 saniye eklendi | `440c221` |
| 14 | 01.01.2027 | 3 | [authentication](authentication.md) Adım 2 | Giriş, kayıt, hesap durumu | Dört rol gerçek hesapla girdi, yeni firma kaydı bekletildi ve onaydan sonra açıldı. Ayarlar ekranı daha olmadığı için çıkış düğmesi geçici sayfaya kondu | `440c221` |
| 15 | 01.01.2027 | 3 | Serbest prompt, aşağıda | Testlerin profesyonel düzene getirilmesi | Ortak test adımları, erişilebilirlik kontrolleri, tek komutla çalıştırma ve kapsam ölçümü eklendi: 412 yerel, 52 backend testi, kapsam %98. Yeni backend testi gerçek bir hata buldu: veritabanı Kilis'i Kırıkkale'den önce sıralıyordu, uygulamada düzeltildi. Kod 13 yerden bilerek bozuldu, 12'si yakalandı. Yakalanmayan düğme yüksekliği için test eklendi | `440c221` |
| 16 | 01.01.2027 | 4 | [product-catalog](product-catalog.md) Adım 1 | Ürünlerim ve Ürün Formu | Ürün ekleme, düzenleme ve silme emülatörde gerçek veritabanıyla denendi. Teklifte kullanılan ürün silinemedi ve nedeni yazdı. Modüldeki `kategoriAdi` alanı etiketin rengi için yetmedi, ürün kategorinin kendisini taşıyor, doküman düzeltildi. Silme düğmesi için `FormSayfasi` parçasına onay isteyen ikinci işlem eklendi | `bf9d52d` |
| 17 | 01.01.2027 | 4 | [product-catalog](product-catalog.md) Adım 2 | Firmalar ve Firma Detayı | Test bir hata buldu: seçili şehir yenilenen listeden düşünce kutuda "Hepsi" yazıyor ama liste süzülü kalıyordu, düzeltildi. Emülatör ikincisini buldu: firmadan geri dönünce klavye kendiliğinden açılıyordu, düzeltildi ve testi eklendi | `bf9d52d` |
| 18 | 01.01.2027 | 4 | [profile-settings](profile-settings.md) Adım 1 | Profil ve Profil Düzenle | Adres ve tanıtım sınırları modülde yazmıyordu, veritabanından alınıp dokümana eklendi. Ekranlar ortak bir tür için repository dosyasını çağırıyordu, katman kuralına uysun diye tür `models/` içine taşındı. Backend testleri `hesap_test` yerine ayrı `profil_test` dosyasına yazıldı, prompt düzeltildi | `bf9d52d` |
| 19 | 01.01.2027 | 4 | [profile-settings](profile-settings.md) Adım 2 | Ayarlar ve Şifre Değiştir | Gerçek sunucuda şifre değişince eski şifreyle girilemediği, açık oturumun sürdüğü ve diğer cihazdaki oturumun kapandığı görüldü. Kod 19 yerden bilerek bozuldu, testler 19'unu da yakaladı | `bf9d52d` |
| 20 | 01.01.2027 | 5 | [tender](tender.md) Adım 1 | İhaleler, arama ve süzgeçler | Her süzgecin listesi ayrı tutuluyor, öncekinin geç gelen yanıtı karışmıyor. Prompt'taki kaçırma kuralı `*` için yetmedi: API bunu da joker sayıyor, test ve doküman buna göre yazıldı. Süzgeç seçilmeden boş kalan liste için modüle ayrı bir metin eklendi | `6dabb4f` |
| 21 | 01.01.2027 | 5 | [tender](tender.md) Adım 2 | İhale Detayı ve Takip Ettiklerim | Aynı ihale dört rolle emülatörde açıldı, düğmeler tabloya uydu. Ekran görüntüsünde son kartın telefonun gezinme çubuğu altında kaldığı görüldü. Ortak ekran testlerine kural olarak eklenince aynı hata Firmalar, Firma Detayı ve Ayarlar ekranlarında da çıktı, hepsi düzeltildi. Düğme fonksiyonuna kazananın seçildiği bilgisi de gerekti, prompt düzeltildi | `6dabb4f` |
| 22 | 01.01.2027 | 5 | [tender](tender.md) Adım 3 | İhalelerim, İhale Formu, silme ve iptal | Emülatörde üç şartlı ihale açıldı, başka bir ihale düzenlenip silindi, açık ihale iptal edildi, firmalara bildirim satırı düştü. Prompt iptal için `OnayPenceresi` diyordu ama o metin almıyor, yerine `NedenPenceresi` yazıldı ve prompt düzeltildi. Kod 12 yerden bilerek bozuldu, testler 12'sini de yakaladı | `6dabb4f` |
| 23 | 01.01.2027 | 6 | Serbest prompt, aşağıda | Onaysız firmaları gizleme | Yeni veritabanı dosyası `0007`: onay bekleyen veya askıdaki firma ve ürünleri başkalarına görünmez. Test önce yazıldı ve kaldı, dosya uygulanınca geçti. Firma adı doğrudan okunsaydı, sonradan askıya alınan firmanın teklifi kurumun listesinde adsız kalırdı. Ad bu yüzden bir fonksiyondan okunuyor ve bunun da testi var | `a9005c0` |
| 24 | 01.01.2027 | 6 | [bid](bid.md) Adım 1 | Teklif Formu | 48,50 TL ve 5.000 çift için 242.500,00 TL görüldü, iki kez gönderince tek satır kaldı. Emülatörde ekran okuyucunun şartı seçeneklerden sonra ve açıklama alanının adıyla birlikte okuduğu görüldü, düzeltildi ve testi eklendi. Modüldeki biçim mesajı uygulamadakinden farklıydı, doküman düzeltildi | `a9005c0` |
| 25 | 01.01.2027 | 6 | [price-range](price-range.md) Adım 1 | Teklif aralığı kartı | Örnek veride 225.000, 240.000 ve 275.000 TL görüldü. Üç tutar telefonda yan yana sığmadığı için alt alta diziliyor, geniş ekranda yan yana. Aralık dışındaki fiyat uyarıyla gönderildi | `a9005c0` |
| 26 | 01.01.2027 | 6 | [price-range](price-range.md) Adım 2 | Hesabın testi | 7 fiyatlık örnek 42, 48 ve 55 TL verdi. Beklenen değerler elle hesaplandı. Dün kapanan ihale hesaba giriyor, bugün biten girmiyor. Tam 12 ay önce kapanan giriyor, bir gün eskisi girmiyor | `a9005c0` |
| 27 | 01.01.2027 | 6 | [bid](bid.md) Adım 2 | Tekliflerim ve Teklif Detayı | Başkasının teklifi ile hiç olmayan teklif aynı yanıtı veriyor: "Teklif bulunamadı." Teklif düzenleme formundan geri çekilince detay sayfası da kapanıyor, yoksa silinmiş teklifi gösterirdi | `a9005c0` |
| 28 | 01.01.2027 | 6 | [bid](bid.md) Adım 3 | Gelen Teklifler ve Kazanan Seçimi | Emülatörde iki firma teklif verdi, ihale kapandı, kurum kazananı seçti, iki firma farklı sonuç gördü. Modülde iki durum eksikti: teklif gelmeden kapanan ihale ve başka kurumun ihalesi. İkisine de metin eklendi. Teklif yoksa Kazananı seç düğmesi artık görünmüyor. Kod 15 yerden bilerek bozuldu, testler 15'ini de yakaladı | `a9005c0` |
| 29 | 01.01.2027 | 6 | [bid](bid.md) Adım 4 | Gizlilik denetimi | Açık bulunmadı. Denenen yollar ve bilinen iki sınır aşağıda. `teklif_inceleyebilir` içindeki durum kontrolü test projesinde kaldırılınca 5 test kaldı, geri konunca geçti | `a9005c0` |
| 30 | 01.01.2027 | 7 | [user-management](user-management.md) Adım 1 | Kullanıcılar | Liste 30'ar yüklendiği için arama ilk hâlinde yalnızca inmiş hesaplarda arıyordu, sonuç azalınca kalan sayfalar da yükleniyor. Emülatörde listenin sırasız göründüğü fark edildi: sıra kişi adına göreydi ama başlıkta kuruluş yazıyordu. Başlığa kişi adı alındı | `0b69045` |
| 31 | 01.01.2027 | 7 | [user-management](user-management.md) Adım 2 | Kullanıcı Detayı, onay ve askıya alma | Emülatörde yeni kurum kaydoldu, yönetici vergi numarasını görüp onayladı, kurum ihale açtı. Oturumu açıkken askıya alınan firma hiçbir veri göremedi, uygulamaya dönünce nedeni okudu. İşlem sürerken sayfadan çıkılınca liste eski kalıyordu, önce testi yazıldı, sonra düzeltildi | `0b69045` |
| 32 | 01.01.2027 | 7 | [role-management](role-management.md) Adım 1 | Roller ve Yetkiler | Kurumdan ihale açma yetkisi kaldırıldı, kurum uygulamaya dönünce İhalelerim sekmesi ve İhale aç düğmesi kayboldu, geri verilince geldi. Modüldeki `Yetki` modelinin adı, koddaki yetki sabitleriyle çakıştı. Modele `YetkiTanimi` dendi, modül düzeltildi | `0b69045` |
| 33 | 01.01.2027 | 7 | [role-management](role-management.md) Adım 2 | Yönetici ataması ve testler | Yöneticiye `teklif.incele` satırı elle yazıldı, yönetici yine teklif göremedi (G25). İşlem kaydını kimliğe göre sıralayan test bazen kalıyordu, çünkü kimlik sıralı değil. Zamana göre sıralanınca testler art arda iki kez geçti | `0b69045` |
| 34 | 01.01.2027 | 7 | [product-catalog](product-catalog.md) Adım 3 | Kategoriler ve Ürün Türleri | Eklenen kategori uygulama yeniden başlatılmadan ihale formunda görünüyor. Birimin değişmesi eski ihalelerin miktarını da yeni birimle gösteriyor, kural yazılmadı, forma uyarı kondu. Faz 7 kodu 15 yerden bilerek bozuldu, testler 14'ünü yakaladı. Yakalanmayan yerdeki ayarın gereksiz olduğu anlaşıldı ve ayar silindi | `0b69045` |
| 35 | 01.01.2027 | 8 | [notification](notification.md) Adım 1 | Bildirimler ve zil | İlk hâlinde bildirim listeden hemen kalkıyor, silinemezse geri geliyordu. Test, hata hızlı dönünce Flutter'ın ekranı çizemediğini gösterdi. Satır artık sunucu silince kalkıyor. Ekran okuyucu kullanan kişi kaydıramadığı için aynı işlem menüye de kondu | `ea6484c` |
| 36 | 01.01.2027 | 8 | [notification](notification.md) Adım 2 | Canlı akış | Backend testi gerçek bir hata buldu: kanal açıldı denildikten sonra Supabase dinlemeyi birkaç saniye daha hazırlıyor, aradaki bildirim hiç gelmiyordu. Hazır olayı beklenince düzeldi, modüle yazıldı. Emülatörde kurum ihale açınca firmanın zili kendiliğinden arttı. Yanıt gelince ekranda hâlâ "Yanıt bekleniyor" yazdığı görüldü, açık ekran da yenileniyor | `ea6484c` |
| 37 | 01.01.2027 | 8 | [dashboard](dashboard.md) Adım 1 | Ana Sayfa | Ürün ve ihale işlemlerinden sonra ana sayfayı yenileyen çağrı, Riverpod'da döngü hatası veriyordu. Eski ekranların testleri yakaladı. Dört rolle her karta emülatörde dokunuldu. Aynı karta ikinci dokunuşta da süzgeç uygulansın diye her dokunuşa numara verildi. Kart başlıkları modülde yazmıyordu, tablo eklendi | `ea6484c` |
| 38 | 01.01.2027 | 8 | [reporting](reporting.md) Adım 1 | Raporlar | Dönemin başlangıcı telefonun değil sunucunun tarihinden hesaplanıyor. 31 Ağustos'tan 6 ay öncesi 3 Mart'a taşmasın diye ayın son gününde tutuldu. Emülatörde rapordaki 5 kapalı ihale, İhaleler ekranındakiyle aynı | `ea6484c` |
| 39 | 01.01.2027 | 8 | [reporting](reporting.md) Adım 2 | İşlem Kayıtları | Açık ihaleye teklif verildi, denetçinin kayıtlarında yalnızca "İhale açıldı" göründü (G26). Gün süzgeci Türkiye saatine göre, gece yarısının iki yanındaki kayıtlarla denendi | `ea6484c` |
| 40 | 01.01.2027 | 8 | [tender-questions](tender-questions.md) Adım 1 | İhale Soruları | Soru alanı yerine Soru sor düğmesi ve alttan açılan form yapıldı, çünkü klavye açılınca sabit alan küçük ekranda listeyi kapatırdı. Yanıttaki alanların tam listesi testte. Faz 8 kodu 17 yerden bilerek bozuldu, testler 16'sını ilk seferde yakaladı, kalan testin eksiği giderildi | `ea6484c` |
| 41 | 01.01.2027 | 9 | [testing](testing.md) Adım 1 | Eksik testleri bulma | G1-G26, K1-K7 ve 68 modül senaryosu, testin adına değil içeriğine bakılarak eşlendi. 9 zayıf veya eksik satır çıktı, listesi aşağıda. En büyük boşluk yetkilerdeydi: 13 yetkiden yalnızca 3'ünün veritabanında durdurduğu deneniyordu. 5 satır elle kontrol edildi, doğruydu | `d53da67` |
| 42 | 01.01.2027 | 9 | [testing](testing.md) Adım 2 | Eksik testleri yazma | Zayıf ve eksik satırların hepsi tamamlandı. 6 kural test projesinde bilerek bozuldu, yeni testlerin 6'sı da kaldı, kurallar geri alınınca geçti. Üç eski testin test projesinde işlem kaydı bıraktığı fark edildi, temizlikleri düzeltildi | `d53da67` |
| 43 | 01.01.2027 | 9 | [testing](testing.md) Adım 3 | Uçtan uca üç akış | Üç akış art arda iki kez geçti. İlk çalıştırmada kalmalarının nedeni testti: biri açık ihalede olmayan düğmeyi arıyor, biri sayfa geçişi bitmeden geri basıyordu. Denetçi akışı, ekran hata gösterse de geçebiliyordu, hata kutusu da aranır oldu. Uygulama 3 yerden bilerek bozuldu, üç akış da kaldı. Öğrenilenler prompt'a yazıldı | `d53da67` |
| 44 | 02.01.2027 | 9 | [testing](testing.md) Adım 4 | Ekran ve APK kontrolü | 30 ekran emülatörde dört rolle, gerçek veriyle ve üç boyutta açıldı, sonra uçak modunda denendi. Taşma, sonsuz yükleniyor ve İngilizce mesaj çıkmadı. Bir hata bulundu: açık form gönderilirken internet kesilince "Bağlantı kurulamadı" yerine "Bir sorun oluştu" yazıyordu. Kopan bağlantıyı üreten test yazıldı, kaldı, düzeltince geçti. Release APK internete bağlandı. Gizli anahtar ve örnek şifre APK içinde değerleriyle arandı, yok. `lib/` aramalarında sorunlu sonuç yok | `d53da67` |
| 45 | 02.01.2027 | 10 | Serbest prompt, aşağıda | README, ekran görüntüleri ve dokümanların son denetimi | README kurulum adımları ve 12 görüntüyle yazıldı, görüntüler release APK'dan alındı. Dokümandaki tablo ve sütunlar gerçek veritabanıyla, ekran metinleri ve sınıf adları kodla karşılaştırıldı. 4 küçük fark düzeltildi: secret anahtarı uçtan uca testlerin de kullandığı yazmıyordu, commit mesajı örneği kullanılandan farklıydı, kurallardaki örnek sağlayıcı adı kodda yoktu, kabul kutularının neden boş olduğu belirsizdi | `e3f75a1` |
| 46 | 02.01.2027 | 10 | Serbest prompt, aşağıda | Uygulama simgesi ve yeni APK | Flutter'ın varsayılan simgesi yerine giriş ekranındaki sağlık çantası çizildi, yeni paket eklenmedi. İlk akla gelen beyaz üstüne kırmızı artı Kızılhaç amblemine benzediği için kullanılmadı, neden docs/05'e yazıldı. Emülatörde uygulama listesinde ve açılışta görüldü. APK içindeki gizli anahtar aramasının ilk sonucu geçersizdi: dosyalar açılmamıştı, içinde olması gereken anahtar da bulunamayınca anlaşıldı. Düzgün açılıp yeniden arandı, gizli değer yok | `b9d4793` |
| 47 | 02.01.2027 | 10 | Serbest prompt, aşağıda | Prompt dosyalarının ayrıntılandırılması | 41 adımın her birine çıktı tablosu, iş sırası ve kontrol bölümü eklendi. Prompt kutuları değiştirilmedi, çünkü yukarıdaki sonuçlar onlardan çıktı. Tablolardaki dosyalar git geçmişiyle karşılaştırıldı: üç satırda o fazda hiç değişmemiş bir dosya yazıyordu, bazı dosyalar da eksikti, düzeltildi. Yazılan SQL kontrol sorguları test projesinde çalıştırıldı, hepsi yazılan sonucu verdi | `a80256b` |

## Tam metinler

Dosyası olmayan prompt'lar buraya yazılır. Dosyası olanlar için dosyanın adı yeter.

### 1. Plan ve dokümanlar

> medihal-e, buranın içindeki Obsidian bağlantılı projenin iş bölümü kısmını mobil projem için de aynısını yapmak istiyorum. Hocanın verdiği ödevi atacağım, ona göre medihal-e'nin mobil versiyonunu yapacağım. Hocanın proje dizini aynı olsun (`lib`, `docs`), kodları bunun içine yazarız. Planı yine web kısmında olduğu gibi fazlara böl, aynı şekilde plan dosyamız olsun. En az 20 ekran ve en az 15 tablo olacak. Prompts kısmına iyi dikkat et, hoca orayı çok önemsiyor. Flutter ve Dart ile yapacağız.

Ek olarak ödev duyurusunun metni verildi. Prompt'un yazımı düzeltildi, anlamı değiştirilmedi.

### 15. Testlerin düzeni

> Tüm testleri olabildiğince profesyonel bir biçimde hazırla.

Faz 3 sürerken verildi. Kapsamı şöyle yorumlandı: ortak düzen ve yazım kuralları, ekranların ortak kurallarla denenmesi, servis katmanının gerçek sunucuyla denenmesi, tek komut ve kapsam ölçümü. Kurallar `common-rules.md` ve `test/README.md` dosyalarına yazıldı, sonraki modüllerde de geçerlidir.

### 23. Onaysız firmalar

> Evet gönder, firmaları gizle, sonra Faz 6'ya başla.

Faz 4'te açık kalan soruya verilen yanıt: onay bekleyen ve askıya alınmış firmalar Firmalar listesinde görünsün mü? Kapsamı şöyle yorumlandı: firmanın kendisi ve yönetici dışında kimse firmayı ve ürünlerini okuyamaz, kural veritabanındadır.

### 29. Gizlilik denetiminin sonucu

`docs/02` "Kim neyi görür?" tablosunun her hücresi bir testle eşleşiyor. Denenen dolaylı yollar: teklif sayısı, teklif aralığı, ihale özeti, ana sayfa ve rapor sayıları, bildirim metinleri ve başkasının bildirimi, işlem kayıtları, rakibin ürününü silme denemesi, hata mesajları, API'nin kesin ve tahmini satır sayısı. Fiyat `lib/` içinde loga, adrese veya hata metnine yazılmıyor.

Bilinen iki sınır:

- Teklif aralığındaki üç değer, kapanmış ihalelerdeki gerçek fiyatlardır. Hangi firmanın veya ihalenin fiyatı olduğu yazmaz. G17 bunu bilerek böyle tanımlar.
- API'nin tahmini satır sayısı veritabanının istatistiklerinden gelir. Bugünkü veride teklif verilen ile verilmeyen ihaleyi ayırmıyor. Tablo çok büyürse yaklaşık bir sayı verebilir, fiyat vermez.

### 41. Test denetiminin sonucu

Zayıf veya eksik bulunan satırlar ve Adım 2'den sonraki durumları:

| Kural | Eksik olan | Şimdi |
|---|---|---|
| G6 | Yalnızca ihale başlığı deneniyordu | `kaynak_test`, `lib/` içinde HTML ve bağlantı çalıştıran kod olmadığını arar |
| G12 | En büyük fiyat ile en büyük miktarın çarpımı denenmiyordu | Toplam kuruşu kuruşuna karşılaştırılır |
| G20 | Yalnızca kurum hesabı ve 9 tablo deneniyordu | Üç rol, bütün tablolar, görünümler ve fonksiyonlar. Liste migration dosyalarından okunur |
| G22 | 13 yetkiden 3'ü kapatılıp deneniyordu | 22 rol ve yetki eşleşmesinin hepsi |
| G22 | `teklif.incele` firmaya elle yazılırsa ne olacağı denenmiyordu | Rakip teklif yine görünmez |
| G26 | 18 işlemden 8'inin kaydı deneniyordu | 18 işlemin hepsi: yapanın adı var, fiyat yok |
| K3, K6, K7 | Kodda ondalık para, log ve örnek veri arayan test yoktu | `kaynak_test` |

### 45. Teslim hazırlığı

> Evet gönder, sonra Faz 10'a başla.

Faz 10 kod üretmediği için prompt dosyası yoktur. Kapsamı plandaki "Teslim" listesinden alındı: README, ekran görüntüleri, dokümanların uygulamayla karşılaştırılması ve APK'nın yayımlanmaya hazırlanması.

### 46. Uygulama simgesi

> Evet gönder, sonra simgeyi yap ve yeni APK üret.

### 47. Prompt dosyalarının ayrıntısı

> `docs/prompts` kısmını daha da ayrıntılandır ve işle. Dosyaların çıktıları ne olacak, hangi dosyalar gelecek, adımların ayrıntıları, hepsini ayrıntılandır.

Prompt'un yazımı düzeltildi, anlamı değiştirilmedi. Uygulama kodu değişmedi.
