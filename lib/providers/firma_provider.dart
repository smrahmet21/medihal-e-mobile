import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/firma.dart';
import '../repositories/firma_repository.dart';
import 'oturum_provider.dart';

/// Firmaların bilgisini başkaları değiştirir. Bu yüzden ekran kapanınca unutulur, her açılışta okunur.

final firmalarProvider = FutureProvider.autoDispose<List<Firma>>((ref) {
  ref.watch(kullaniciKimligiProvider);
  return ref.watch(firmaRepositoryProvider).firmalar();
});

final firmaDetayiProvider = FutureProvider.autoDispose
    .family<FirmaDetayi, String>((ref, id) {
      ref.watch(kullaniciKimligiProvider);
      return ref.watch(firmaRepositoryProvider).detay(id);
    });
