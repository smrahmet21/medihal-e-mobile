import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/bicim.dart';
import '../core/hatalar.dart';
import '../models/sehir.dart';
import '../services/supabase_service.dart';

final katalogRepositoryProvider = Provider<KatalogRepository>(
  (ref) => KatalogRepository(ref.watch(supabaseProvider)),
);

class KatalogRepository {
  const KatalogRepository(this._supabase);

  final SupabaseClient _supabase;

  /// Giriş yapmadan okunabilen tek tablo, kayıt formu kullanır.
  Future<List<Sehir>> sehirler() => hatayiCevirerek(() async {
    final satirlar = await _supabase.from('sehir').select('id, ad');
    return satirlar.map(Sehir.fromJson).toList()
      ..sort((a, b) => turkceKarsilastir(a.ad, b.ad));
  });
}
