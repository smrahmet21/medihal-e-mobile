import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/urun.dart';
import '../repositories/urun_repository.dart';
import 'ana_sayfa_provider.dart';
import 'oturum_provider.dart';

/// Giriş yapmış firmanın ürünleri. E19, E20 ve teklif formu kullanır.
final urunlerimProvider = AsyncNotifierProvider<UrunlerimNotifier, List<Urun>>(
  UrunlerimNotifier.new,
);

class UrunlerimNotifier extends AsyncNotifier<List<Urun>> {
  @override
  Future<List<Urun>> build() async {
    final firmaId = ref.watch(kurulusIdProvider);
    if (firmaId == null) return const [];
    return ref.watch(urunRepositoryProvider).firmaninUrunleri(firmaId);
  }

  /// [id] verilmezse yeni ürün ekler.
  Future<void> kaydet({
    String? id,
    required int kategoriId,
    required String ad,
    required String aciklama,
  }) async {
    final urunler = ref.read(urunRepositoryProvider);
    if (id == null) {
      await urunler.ekle(
        firmaId: ref.read(kurulusIdProvider)!,
        kategoriId: kategoriId,
        ad: ad,
        aciklama: aciklama,
      );
    } else {
      await urunler.guncelle(
        id,
        kategoriId: kategoriId,
        ad: ad,
        aciklama: aciklama,
      );
    }
    _yenile();
  }

  Future<void> sil(String id) async {
    await ref.read(urunRepositoryProvider).sil(id);
    _yenile();
  }

  /// Firmanın alanı değişmiş olabilir, ana sayfadaki sayı da yenilenir.
  void _yenile() => ref
    ..invalidateSelf()
    ..anaSayfayiYenile();
}
