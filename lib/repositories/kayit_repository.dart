import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/bicim.dart';
import '../core/hatalar.dart';
import '../models/islem_kaydi.dart';
import '../services/supabase_service.dart';

final kayitRepositoryProvider = Provider<KayitRepository>(
  (ref) => KayitRepository(ref.watch(supabaseProvider)),
);

/// Uygulama kayıt yazmaz ve silmez, yalnızca okur (G26).
class KayitRepository {
  const KayitRepository(this._supabase);

  static const sayfaBoyu = 30;

  final SupabaseClient _supabase;

  /// Yeniden eskiye. Açık ihalenin teklif kayıtlarını veritabanı hiç göndermez.
  Future<List<IslemKaydi>> kayitlar(KayitSuzgeci suzgec, {int atla = 0}) =>
      hatayiCevirerek(() async {
        var sorgu = _supabase
            .from('islem_kaydi')
            .select('id, yapan_adi, islem, ihale_id, aciklama, zaman');
        if (suzgec.islem case final islem?) sorgu = sorgu.eq('islem', islem);
        if (suzgec.ilkGun case final gun?) {
          sorgu = sorgu.gte('zaman', _gunBasi(gun));
        }
        if (suzgec.sonGun case final gun?) {
          sorgu = sorgu.lt(
            'zaman',
            _gunBasi(DateTime(gun.year, gun.month, gun.day + 1)),
          );
        }
        final satirlar = await sorgu
            .order('zaman', ascending: false)
            .order('id', ascending: true)
            .range(atla, atla + sayfaBoyu - 1);
        return satirlar.map(IslemKaydi.fromJson).toList();
      });

  /// Günün Türkiye saatiyle başlangıcı.
  static String _gunBasi(DateTime gun) => '${gunKodu(gun)}T00:00:00+03:00';
}
