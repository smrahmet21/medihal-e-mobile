import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/ortam.dart';
import 'uygulama.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Ortam.kontrolEt();

  Intl.defaultLocale = 'tr_TR';
  await initializeDateFormatting('tr_TR');

  await Supabase.initialize(
    url: Ortam.supabaseUrl,
    publishableKey: Ortam.supabasePublishableKey,
  );

  // Riverpod hata veren sağlayıcıyı kendiliğinden yeniden dener, yetki hatasında bu boşuna istek demektir.
  runApp(ProviderScope(retry: (sayi, hata) => null, child: const Uygulama()));
}
