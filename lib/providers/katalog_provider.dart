import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/kategori.dart';
import '../models/sehir.dart';
import '../models/urun_turu.dart';
import '../repositories/katalog_repository.dart';
import 'firma_provider.dart';
import 'ihale_provider.dart';
import 'oturum_provider.dart';

/// Seyrek değişen listeler. Oturum boyunca bellekte kalır, kullanan ekran aşağı çekilince yenilenir.

final sehirlerProvider = FutureProvider<List<Sehir>>(
  (ref) => ref.watch(katalogRepositoryProvider).sehirler(),
);

// Giriş yapmadan okunursa boş gelirdi, bu yüzden ikisi de kimliği izler.

final kategorilerProvider =
    AsyncNotifierProvider<KategorilerNotifier, List<Kategori>>(
      KategorilerNotifier.new,
    );

class KategorilerNotifier extends AsyncNotifier<List<Kategori>> {
  @override
  Future<List<Kategori>> build() {
    ref.watch(kullaniciKimligiProvider);
    return ref.watch(katalogRepositoryProvider).kategoriler();
  }

  /// [id] verilmezse yeni kategori ekler.
  Future<void> kaydet({int? id, required String ad, required String renk}) =>
      _yaz((katalog) => katalog.kategoriKaydet(id: id, ad: ad, renk: renk));

  Future<void> aktiflikDegistir(int id, {required bool aktif}) =>
      _yaz((katalog) => katalog.kategoriAktifligi(id, aktif: aktif));

  Future<void> _yaz(Future<void> Function(KatalogRepository) istek) async {
    await istek(ref.read(katalogRepositoryProvider));
    ref
      ..invalidateSelf()
      // Kategorinin adı ve rengi bu listelerde de yazar.
      ..invalidate(ihalelerProvider)
      ..invalidate(firmalarProvider);
  }
}

final urunTurleriProvider =
    AsyncNotifierProvider<UrunTurleriNotifier, List<UrunTuru>>(
      UrunTurleriNotifier.new,
    );

class UrunTurleriNotifier extends AsyncNotifier<List<UrunTuru>> {
  @override
  Future<List<UrunTuru>> build() {
    ref.watch(kullaniciKimligiProvider);
    return ref.watch(katalogRepositoryProvider).urunTurleri();
  }

  /// [id] verilmezse yeni ürün türü ekler.
  Future<void> kaydet({
    int? id,
    required int kategoriId,
    required String ad,
    required String birim,
  }) => _yaz(
    (katalog) => katalog.urunTuruKaydet(
      id: id,
      kategoriId: kategoriId,
      ad: ad,
      birim: birim,
    ),
  );

  Future<void> aktiflikDegistir(int id, {required bool aktif}) =>
      _yaz((katalog) => katalog.urunTuruAktifligi(id, aktif: aktif));

  Future<void> _yaz(Future<void> Function(KatalogRepository) istek) async {
    await istek(ref.read(katalogRepositoryProvider));
    ref
      ..invalidateSelf()
      // İhale kartında ürünün adı ve birimi yazar.
      ..invalidate(ihalelerProvider);
  }
}
