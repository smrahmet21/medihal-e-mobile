import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/hatalar.dart';
import '../models/ihale_sorusu.dart';
import '../services/supabase_service.dart';

final soruRepositoryProvider = Provider<SoruRepository>(
  (ref) => SoruRepository(ref.watch(supabaseProvider)),
);

/// Soru tablosuna doğrudan erişim yoktur, soranın adı yalnızca veritabanında kalır (G24).
class SoruRepository {
  const SoruRepository(this._supabase);

  final SupabaseClient _supabase;

  /// Yeniden eskiye.
  Future<List<IhaleSorusu>> sorular(String ihaleId) =>
      hatayiCevirerek(() async {
        final satirlar = await _supabase.rpc<List<dynamic>>(
          'ihale_sorulari',
          params: {'p_ihale_id': ihaleId},
        );
        return [
          for (final satir in satirlar)
            IhaleSorusu.fromJson(satir as Map<String, dynamic>),
        ];
      });

  Future<void> sor(String ihaleId, String soru) => hatayiCevirerek(
    () => _supabase.rpc<void>(
      'soru_sor',
      params: {'p_ihale_id': ihaleId, 'p_soru': soru},
    ),
  );

  Future<void> yanitla(String soruId, String yanit) => hatayiCevirerek(
    () => _supabase.rpc<void>(
      'soru_yanitla',
      params: {'p_soru_id': soruId, 'p_yanit': yanit},
    ),
  );
}
