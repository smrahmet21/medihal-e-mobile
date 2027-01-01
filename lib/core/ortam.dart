/// Supabase bağlantı ayarları. Derleme sırasında env/uygulama.json dosyasından gelir.
abstract final class Ortam {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// APK üretilirken `--dart-define=SURUM=1.0.0` ile verilir.
  static const surum = String.fromEnvironment(
    'SURUM',
    defaultValue: 'geliştirme',
  );

  /// Eksik ayarla açılan uygulama her istekte anlaşılmaz bir ağ hatası verirdi, bu yüzden baştan durur.
  static void kontrolEt({
    String url = supabaseUrl,
    String anahtar = supabasePublishableKey,
  }) {
    final eksikler = [
      if (url.isEmpty) 'SUPABASE_URL',
      if (anahtar.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ];
    if (eksikler.isEmpty) return;
    throw StateError(
      'Eksik ayar: ${eksikler.join(', ')}. env/uygulama.json dosyasını doldurup uygulamayı '
      '--dart-define-from-file=env/uygulama.json ile çalıştırın.',
    );
  }
}
