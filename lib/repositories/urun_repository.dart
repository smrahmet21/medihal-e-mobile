import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/bicim.dart';
import '../core/hatalar.dart';
import '../models/urun.dart';
import '../services/supabase_service.dart';
import 'katalog_repository.dart';

final urunRepositoryProvider = Provider<UrunRepository>(
  (ref) => UrunRepository(ref.watch(supabaseProvider)),
);

/// Ürünü gösteren bütün sorgular bu sütunları okur.
const urunSutunlari =
    'id, firma_id, ad, aciklama, kategori($kategoriSutunlari)';

class UrunRepository {
  const UrunRepository(this._supabase);

  final SupabaseClient _supabase;

  /// Kategoriye, sonra ada göre sıralı.
  Future<List<Urun>> firmaninUrunleri(String firmaId) =>
      hatayiCevirerek(() async {
        final satirlar = await _supabase
            .from('urun')
            .select(urunSutunlari)
            .eq('firma_id', firmaId);
        return urunleriSirala(satirlar.map(Urun.fromJson));
      });

  Future<void> ekle({
    required String firmaId,
    required int kategoriId,
    required String ad,
    required String aciklama,
  }) => hatayiCevirerek(
    () => _supabase.from('urun').insert({
      'firma_id': firmaId,
      'kategori_id': kategoriId,
      'ad': ad,
      'aciklama': aciklama,
    }),
  );

  Future<void> guncelle(
    String id, {
    required int kategoriId,
    required String ad,
    required String aciklama,
  }) => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('urun')
        .update({'kategori_id': kategoriId, 'ad': ad, 'aciklama': aciklama})
        .eq('id', id)
        .select('id');
    if (satirlar.isEmpty) throw const YetkiHatasi();
  });

  Future<void> sil(String id) => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('urun')
        .delete()
        .eq('id', id)
        .select('id');
    if (satirlar.isEmpty) throw const YetkiHatasi();
  });
}

List<Urun> urunleriSirala(Iterable<Urun> urunler) =>
    urunler.toList()..sort((a, b) {
      final kategori = turkceKarsilastir(a.kategori.ad, b.kategori.ad);
      return kategori != 0 ? kategori : turkceKarsilastir(a.ad, b.ad);
    });
