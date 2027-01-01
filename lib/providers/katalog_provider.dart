import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/kategori.dart';
import '../models/sehir.dart';
import '../models/urun_turu.dart';
import '../repositories/katalog_repository.dart';
import 'oturum_provider.dart';

/// Seyrek değişen listeler. Oturum boyunca bellekte kalır, kullanan ekran aşağı çekilince yenilenir.

final sehirlerProvider = FutureProvider<List<Sehir>>(
  (ref) => ref.watch(katalogRepositoryProvider).sehirler(),
);

// Giriş yapmadan okunursa boş gelirdi, bu yüzden ikisi de kimliği izler.

final kategorilerProvider = FutureProvider<List<Kategori>>((ref) {
  ref.watch(kullaniciKimligiProvider);
  return ref.watch(katalogRepositoryProvider).kategoriler();
});

final urunTurleriProvider = FutureProvider<List<UrunTuru>>((ref) {
  ref.watch(kullaniciKimligiProvider);
  return ref.watch(katalogRepositoryProvider).urunTurleri();
});
