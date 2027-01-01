# Prompt Günlüğü

Yapay zekâya hangi aşamada ne verildiği, ne çıktığı ve neyin elle düzeltildiği. Her adımdan sonra bir satır eklenir, eski satırlar değiştirilmez.

"Sonuç ve düzeltme" sütunu en önemlisidir: yapay zekâ neyi yanlış yaptı, prompt veya doküman nasıl değişti?

| No | Tarih | Faz | Prompt | İstenen | Sonuç ve düzeltme | Commit |
|---|---|---|---|---|---|---|
| 1 | 31.12.2026 | Hazırlık | Serbest prompt, aşağıda | Web projesinin mobil sürümü için plan, gereksinim ve prompt dokümanları | `docs/` ve `plan/` oluşturuldu. Kod yazılmadı. Kurallar web projesinin kodundan ve planından çıkarıldı, G18-G26 yeni eklendi. Paket sürümleri kaynağından kontrol edildi: Flutter 3.50'de `material` ayrı pakete taşınmış, Supabase'de yeni tablolar için `grant` zorunlu olmuş. İkisi de `common-rules.md` dosyasına yazıldı | Commit sonrası yazılacak |
| 2 | 31.12.2026 | 1 | [project-setup](project-setup.md) Adım 3 | Görseller | 20 fotoğraf web projesindekilerle birebir aynı. Flutter henüz kurulu olmadığı için Adım 1'den önce yapıldı | Commit sonrası yazılacak |
| 3 | 31.12.2026 | 1 | [project-setup](project-setup.md) Adım 1 | Flutter projesi ve paketler | `flutter analyze` temiz, `docs/`, `plan/` ve `.gitignore` değişmedi. Şablon listede olmayan `cupertino_icons` paketini ekledi, elle çıkarıldı ve prompt'a yazıldı. Ön koşuldaki Android Studio gereksizmiş, Android SDK olarak düzeltildi | Commit sonrası yazılacak |
| 4 | 01.01.2027 | 1 | [project-setup](project-setup.md) Adım 2 | Ortam ayarları ve başlangıç | Kod Adım 1'den önce yazılmıştı, sonra denetlendi. Uygulama emülatörde açıldı, env dosyası verilmeyince eksik ayarları adıyla söyledi, 4 test geçti. Prompt'taki yerelleştirme uyarısı gereğinden karışıktı, `material_ui` tek başına yettiği için sadeleştirildi. Prompt'ta test istenmemişti, eklendi | Commit sonrası yazılacak |

## Tam metinler

Dosyası olmayan prompt'lar buraya yazılır. Dosyası olanlar için dosyanın adı yeter.

### 1. Plan ve dokümanlar

> medihal-e, buranın içindeki Obsidian bağlantılı projenin iş bölümü kısmını mobil projem için de aynısını yapmak istiyorum. Hocanın verdiği ödevi atacağım, ona göre medihal-e'nin mobil versiyonunu yapacağım. Hocanın proje dizini aynı olsun (`lib`, `docs`), kodları bunun içine yazarız. Planı yine web kısmında olduğu gibi fazlara böl, aynı şekilde plan dosyamız olsun. En az 20 ekran ve en az 15 tablo olacak. Prompts kısmına iyi dikkat et, hoca orayı çok önemsiyor. Flutter ve Dart ile yapacağız.

Ek olarak ödev duyurusunun metni verildi. Prompt'un yazımı düzeltildi, anlamı değiştirilmedi.
