import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/hatalar.dart';
import '../models/profil.dart';
import '../services/supabase_service.dart';

final profilRepositoryProvider = Provider<ProfilRepository>(
  (ref) => ProfilRepository(ref.watch(supabaseProvider)),
);

class ProfilRepository {
  const ProfilRepository(this._supabase);

  final SupabaseClient _supabase;

  /// Kullanıcının kendi profili ve rolünün yetki kodları.
  Future<({Profil profil, Set<String> yetkiler})> kendim(String id) =>
      hatayiCevirerek(() async {
        final satir = await _supabase
            .from('profil')
            .select(
              'id, rol_kodu, ad_soyad, eposta, telefon, vergi_no, durum, durum_notu, '
              'rol(rol_yetki(yetki_kodu))',
            )
            .eq('id', id)
            .single();
        final rol = satir['rol'] as Map<String, dynamic>;
        return (
          profil: Profil.fromJson(satir),
          yetkiler: {
            for (final yetki in rol['rol_yetki'] as List<dynamic>)
              (yetki as Map<String, dynamic>)['yetki_kodu'] as String,
          },
        );
      });
}
