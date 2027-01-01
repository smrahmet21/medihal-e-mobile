import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/ortam.dart';

void main() {
  Matcher eksikAyarHatasi(List<String> gecenler, {String? gecmeyen}) => throwsA(
    isA<StateError>().having(
      (hata) => hata.message,
      'mesaj',
      allOf([
        for (final metin in gecenler) contains(metin),
        if (gecmeyen != null) isNot(contains(gecmeyen)),
      ]),
    ),
  );

  test('iki ayar da doluysa hata vermez', () {
    expect(
      () => Ortam.kontrolEt(url: 'https://ornek.supabase.co', anahtar: 'x'),
      returnsNormally,
    );
  });

  test('yalnızca eksik olan ayarı söyler', () {
    expect(
      () => Ortam.kontrolEt(url: 'https://ornek.supabase.co', anahtar: ''),
      eksikAyarHatasi(['SUPABASE_PUBLISHABLE_KEY'], gecmeyen: 'SUPABASE_URL'),
    );
  });

  test('ikisi de eksikse ikisini ve çalıştırma seçeneğini söyler', () {
    expect(
      () => Ortam.kontrolEt(url: '', anahtar: ''),
      eksikAyarHatasi([
        'SUPABASE_URL',
        'SUPABASE_PUBLISHABLE_KEY',
        '--dart-define-from-file=env/uygulama.json',
      ]),
    );
  });
}
