import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/ortam.dart';

/// `Supabase.instance` uygulamada yalnızca bu dosyada geçer.
final supabaseProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

Future<void> supabaseBaslat() async {
  await Supabase.initialize(
    url: Ortam.supabaseUrl,
    publishableKey: Ortam.supabasePublishableKey,
    // Varsayılan ayarda süre sınırı yoktur, takılan istekte ekran sonsuza kadar yükleniyor kalırdı.
    postgrestOptions: const PostgrestClientOptions(
      requestTimeout: Duration(seconds: 10),
      retryCount: 1,
    ),
  );
}
