# Ortak Kurallar

Yapay zekâ her oturumda önce bu dosyayı okur. Claude Code bunu kökteki `CLAUDE.md` üzerinden kendiliğinden yükler. Başka bir araç kullanılıyorsa sohbetin başına yapıştırılır.

## Proje

MEDİHAL-E Mobil: hastanelerin ihale açtığı, medikal firmaların kapalı teklif verdiği Flutter uygulaması. Backend Supabase'dir. En önemli özellik teklifin gizliliğidir.

## Çalışma şekli

1. Prompt'ta adı geçen dokümanları oku. Kurallar `docs/02`, tablolar `docs/04`, ekranlar `docs/05`, yetkiler `docs/06` dosyasındadır.
2. Dokümanda olmayan tablo, sütun, ekran, rol, yetki veya kural ekleme. Eksik ya da çelişkili bir şey bulursan kod yazmadan önce sor.
3. Yalnızca istenen adımı yap. İlgisiz dosyayı değiştirme, sonraki adıma geçme.
4. Yeni paket ekleme. Gerekli görüyorsan nedenini yaz ve onay bekle.
5. Bir kural koda yansıyorsa yanına numarasını yaz: `// G13`.

## Sürümler

Flutter 3.50.4, Dart 3.14.4. Eski sürümün kodunu yazma:

- `package:flutter/material.dart` değil, `package:material_ui/material_ui.dart`.
- `Supabase.initialize(url:, publishableKey:)`. `anonKey` kullanma.
- `order()` çağrısında `ascending:` değerini her zaman yaz, varsayılanı büyükten küçüğedir.
- Riverpod 3: `Notifier`, `AsyncNotifier`, `FutureProvider`, `StreamProvider`. `StateNotifier` ve kod üretimi kullanma. `ProviderScope(retry: (sayi, hata) => null)`.
- `withOpacity` değil, `withValues(alpha: )`.

## Mimari

- Yön: `screens` ve `widgets` → `providers` → `repositories` ve `services` → Supabase. Katman atlama.
- Supabase yalnızca `services/` ve `repositories/` içinde kullanılır. Tablo, görünüm ve fonksiyon adları yalnızca `repositories/` içinde geçer.
- Repository, arayüz sınıfı olmadan yazılır ve sağlayıcıyla verilir. Testte `overrides` ile sahtesi konur.
- Modeller değişmezdir: `final` alanlar, `const` kurucu, `factory fromJson`.
- Ekran durumu `AsyncValue` olarak tutulur ve `UcDurum` ile gösterilir.

## Adlandırma

- Alan adları Türkçe ve Türkçe karaktersiz: `birimFiyatKurus`, `sonTarih`. Teknik ekler İngilizce: `IhaleRepository`, `ihaleListesiProvider`, `IhaleDetayScreen`.
- Dosya adı `snake_case`: `ihale_detay_screen.dart`.
- Yorum yalnızca kodun kendisinden anlaşılmayan nedeni açıklar.

## Veri

- Para `int` kuruştur. `double` ile para hesaplama, saklama ve karşılaştırma yapma. Çeviri yalnızca `core/bicim.dart` içindedir.
- İhale durumu ve bugünün tarihi sunucudan gelir. `DateTime.now()` yalnızca tarih seçicinin başlangıcı için kullanılır.
- `update` ve `delete` sonrası `.select()` ile dönen satırı kontrol et. Boşsa `YetkiHatasi` fırlat.
- `lib/` içinde sahte veya örnek veri bulunmaz.

## Güvenlik

- Yetki kontrolü veritabanındadır. Düğme gizlemek ek kolaylıktır, tek başına yeterli değildir.
- Yeni tablo: `grant`, satır güvenliği ve kural birlikte yazılır. Biri eksikse tablo bitmemiş sayılır.
- `security definer` fonksiyon: `set search_path = ''`, tablo adları şemasıyla, ilk satırlarda yetki ve sahiplik kontrolü, `revoke execute ... from public, anon`, sonra `grant execute ... to authenticated`.
- Görünüm `with (security_invoker = true)` ile oluşturulur.
- Kural hatası: `raise exception '<Türkçe mesaj>' using errcode = 'P0001', hint = 'G11'`. Yetki hatası: `errcode = '42501'`.
- Teklif fiyatı, şifre ve oturum anahtarı loga, hata mesajına, bildirime ve işlem kaydına yazılmaz. `print` kullanma.
- Secret anahtar `lib/` içinde geçmez.

## Arayüz

- Metinler Türkçedir. Renk ve yazı biçimi `core/tema.dart` dosyasından gelir.
- Veri gösteren her ekranda yükleniyor, hata ve boş durumları bulunur.
- Gönderim sürerken düğme kapalıdır. `await` sonrasında `context` kullanmadan önce `context.mounted` kontrol edilir.
- 360 dp genişlikte ve 1,3 kat yazı boyutunda taşma olmaz.

## Test

- Her modül kendi testleriyle birlikte teslim edilir. Senaryolar modül dokümanının "Test senaryoları" bölümündedir.
- Kural ve yetki testleri `test/backend/` içinde gerçek test projesine karşı çalışır, sahte istemci kullanmaz.
- Kalan testi geçirmek için testi veya kuralı gevşetme. Nedenini bul ve söyle.
- Kuralı doğrulayan testin adı numarasıyla başlar: `G14 rakip firma teklifi göremez`. Sınırlar altı, kendisi ve üstüyle denenir.
- Her yeni ekran `test/destek/ekran.dart` içindeki `ekranKurallari` ile denenir. Ortak adım ve sahteler `test/destek/` içindedir, teste kopyalanmaz.
- Yeni kuralın testi yazılınca kod bilerek bozulur ve testin kaldığı görülür. Ayrıntısı `test/README.md` dosyasındadır.

## Bitirirken

1. `dart run tool/testler.dart` çalıştır. Biçimi, kod denetimini ve bütün testleri kapsar. Sonucu olduğu gibi yaz, çalıştıramadığını belirt.
2. Değişen dosyaları ve kabul ölçütlerinin durumunu listele.
3. Dokümandan ayrıldığın yer varsa söyle.
4. `docs/prompts/prompt-log.md` için bir satır öner.
