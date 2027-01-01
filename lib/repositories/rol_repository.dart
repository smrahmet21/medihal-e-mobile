import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/hatalar.dart';
import '../models/rol.dart';
import '../models/yetki.dart';
import '../services/supabase_service.dart';

final rolRepositoryProvider = Provider<RolRepository>(
  (ref) => RolRepository(ref.watch(supabaseProvider)),
);

class RolRepository {
  const RolRepository(this._supabase);

  final SupabaseClient _supabase;

  Future<List<YetkiTanimi>> yetkiler() => hatayiCevirerek(() async {
    final satirlar = await _supabase.from('yetki').select('kod, ad, modul');
    return satirlar.map(YetkiTanimi.fromJson).toList();
  });

  Future<RolYetkileri> rolYetkileri() => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('rol')
        .select('kod, rol_yetki(yetki_kodu)');
    return {
      for (final satir in satirlar)
        Rol.koddan(satir['kod'] as String): {
          for (final yetki in satir['rol_yetki'] as List<dynamic>)
            (yetki as Map<String, dynamic>)['yetki_kodu'] as String,
        },
    };
  });

  /// G22
  Future<void> yetkiDegistir(Rol rol, String yetki, {required bool acik}) =>
      hatayiCevirerek(
        () => _supabase.rpc<void>(
          'rol_yetkisi_degistir',
          params: {'p_rol': rol.name, 'p_yetki': yetki, 'p_acik': acik},
        ),
      );

  /// Denetçiyi yönetici yapar veya geri alır (G21).
  Future<void> rolDegistir(String profilId, Rol rol) => hatayiCevirerek(
    () => _supabase.rpc<void>(
      'rol_degistir',
      params: {'p_profil_id': profilId, 'p_rol': rol.name},
    ),
  );
}
