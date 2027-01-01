# Prompt Günlüğü

Yapay zekâya hangi aşamada ne verildiği, ne çıktığı ve neyin elle düzeltildiği. Her adımdan sonra bir satır eklenir, eski satırlar değiştirilmez.

"Sonuç ve düzeltme" sütunu en önemlisidir: yapay zekâ neyi yanlış yaptı, prompt veya doküman nasıl değişti?

| No | Tarih | Faz | Prompt | İstenen | Sonuç ve düzeltme | Commit |
|---|---|---|---|---|---|---|
| 1 | 31.12.2026 | Hazırlık | Serbest prompt, aşağıda | Web projesinin mobil sürümü için plan, gereksinim ve prompt dokümanları | `docs/` ve `plan/` oluşturuldu. Kod yazılmadı. Kurallar web projesinin kodundan ve planından çıkarıldı, G18-G26 yeni eklendi. Paket sürümleri kaynağından kontrol edildi: Flutter 3.50'de `material` ayrı pakete taşınmış, Supabase'de yeni tablolar için `grant` zorunlu olmuş. İkisi de `common-rules.md` dosyasına yazıldı | `dd1b2db` |
| 2 | 31.12.2026 | 1 | [project-setup](project-setup.md) Adım 3 | Görseller | 20 fotoğraf web projesindekilerle birebir aynı. Flutter henüz kurulu olmadığı için Adım 1'den önce yapıldı | `dd1b2db` |
| 3 | 31.12.2026 | 1 | [project-setup](project-setup.md) Adım 1 | Flutter projesi ve paketler | `flutter analyze` temiz, `docs/`, `plan/` ve `.gitignore` değişmedi. Şablon listede olmayan `cupertino_icons` paketini ekledi, elle çıkarıldı ve prompt'a yazıldı. Ön koşuldaki Android Studio gereksizmiş, Android SDK olarak düzeltildi | `dd1b2db` |
| 4 | 01.01.2027 | 1 | [project-setup](project-setup.md) Adım 2 | Ortam ayarları ve başlangıç | Kod Adım 1'den önce yazılmıştı, sonra denetlendi. Uygulama emülatörde açıldı, env dosyası verilmeyince eksik ayarları adıyla söyledi, 4 test geçti. Prompt'taki yerelleştirme uyarısı gereğinden karışıktı, `material_ui` tek başına yettiği için sadeleştirildi. Prompt'ta test istenmemişti, eklendi | `dd1b2db` |
| 5 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 1 | 20 tablo | 20 tablo, 11 dizin. 1999 tarihli ve 0 miktarlı ihale doğru kısıttan reddedildi. Telefon biçimi 04'te değil `profile-settings.md` içinde yazıyordu, oradan alındı | Commit sonrası yazılacak |
| 6 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 2 | Yardımcılar ve satır güvenliği | 35 kural, izinler 06 ile aynı. `03` dosyasındaki "yeni tablo kendiliğinden açılmaz" bilgisi bu projeler için yanlış çıktı: bütün izinler `anon` rolüne bile veriliyordu. Varsayılan izin de geri alındı, doküman ve prompt düzeltildi | Commit sonrası yazılacak |
| 7 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 3 | İşlem fonksiyonları ve tetikleyiciler | 13 fonksiyon, 6 tetikleyici. Fonksiyonlar `plpgsql_check` ile denetlendi, bulgu yok. `birim_fiyat` geçen satırlar elle incelendi, hiçbiri mesaj veya kayıt metni değil | Commit sonrası yazılacak |
| 8 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 4 | Görünümler, özetler, sabit veri | Sayılar ve yetki eşleşmeleri tutuyor. Denetçinin "bugünkü kayıt" sayısı gizlenen teklif kayıtlarını saysaydı açık ihaleye teklif geldiği anlaşılırdı, sayıdan çıkarıldı. E22 kartı son tarihi gösterdiği için `teklif_ozeti` görünümüne `son_tarih` eklendi, doküman güncellendi | Commit sonrası yazılacak |
| 9 | 01.01.2027 | 2 | [database-implementation](database-implementation.md) Adım 5 | Örnek veri ve güvenlik testleri | 40 test geçti. Bozma denemesinde 9 gizlilik testi kaldı, kural geri alınınca geçti. Uygulama projesinde 0003 dosyası numara çakışması yüzünden uygulanmadı ve sonrakiler hatasız geçti, tablolar birkaç dakika açık kaldı. İçinde hesap ve ihale yoktu. Fark edilip tamamlandı, iki proje karşılaştırıldı ve prompt'a uyarı eklendi | Commit sonrası yazılacak |

## Tam metinler

Dosyası olmayan prompt'lar buraya yazılır. Dosyası olanlar için dosyanın adı yeter.

### 1. Plan ve dokümanlar

> medihal-e, buranın içindeki Obsidian bağlantılı projenin iş bölümü kısmını mobil projem için de aynısını yapmak istiyorum. Hocanın verdiği ödevi atacağım, ona göre medihal-e'nin mobil versiyonunu yapacağım. Hocanın proje dizini aynı olsun (`lib`, `docs`), kodları bunun içine yazarız. Planı yine web kısmında olduğu gibi fazlara böl, aynı şekilde plan dosyamız olsun. En az 20 ekran ve en az 15 tablo olacak. Prompts kısmına iyi dikkat et, hoca orayı çok önemsiyor. Flutter ve Dart ile yapacağız.

Ek olarak ödev duyurusunun metni verildi. Prompt'un yazımı düzeltildi, anlamı değiştirilmedi.
