import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/bicim.dart';
import '../core/hatalar.dart';
import '../models/ana_sayfa_ozeti.dart';
import '../models/rapor.dart';
import '../services/supabase_service.dart';

final raporRepositoryProvider = Provider<RaporRepository>(
  (ref) => RaporRepository(ref.watch(supabaseProvider)),
);

/// Veritabanında hesaplanan sayılar.
class RaporRepository {
  const RaporRepository(this._supabase);

  final SupabaseClient _supabase;

  Future<AnaSayfaOzeti> anaSayfa() => hatayiCevirerek(
    () async => AnaSayfaOzeti.fromJson(
      await _supabase.rpc<Map<String, dynamic>>('ana_sayfa_ozeti'),
    ),
  );

  /// Sistemde hiç ihale yoksa `null`.
  Future<RaporOzeti?> rapor(RaporDonemi donem) => hatayiCevirerek(() async {
    final bugun = await _bugun();
    if (bugun == null) return null;
    return aralik(donem.baslangic(bugun), bugun);
  });

  Future<RaporOzeti> aralik(DateTime ilkGun, DateTime sonGun) =>
      hatayiCevirerek(
        () async => RaporOzeti.fromJson(
          await _supabase.rpc<Map<String, dynamic>>(
            'rapor_ozeti',
            params: {
              'p_baslangic': gunKodu(ilkGun),
              'p_bitis': gunKodu(sonGun),
            },
          ),
        ),
      );

  /// Bugünün tarihi telefondan değil sunucudan gelir. `kalan_gun`, son tarihten bugünün
  /// çıkarılmasıyla hesaplandığı için herhangi bir ihaleden geri bulunur.
  Future<DateTime?> _bugun() async {
    final satir = await _supabase
        .from('ihale_ozeti')
        .select('son_tarih, kalan_gun')
        .limit(1)
        .maybeSingle();
    if (satir == null) return null;
    final sonTarih = DateTime.parse(satir['son_tarih'] as String);
    return DateTime(
      sonTarih.year,
      sonTarih.month,
      sonTarih.day - (satir['kalan_gun'] as int),
    );
  }
}
