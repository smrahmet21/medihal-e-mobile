import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/islem_kaydi.dart';
import '../models/rapor.dart';
import '../repositories/kayit_repository.dart';
import '../repositories/rapor_repository.dart';
import 'oturum_provider.dart';
import 'sayfali_liste.dart';

/// E30'da seçili dönem.
final raporDonemiProvider =
    NotifierProvider.autoDispose<RaporDonemiNotifier, RaporDonemi>(
      RaporDonemiNotifier.new,
    );

class RaporDonemiNotifier extends Notifier<RaporDonemi> {
  @override
  RaporDonemi build() {
    ref.watch(kullaniciKimligiProvider);
    return RaporDonemi.son12Ay;
  }

  void sec(RaporDonemi donem) {
    state = donem;
    ref.invalidate(raporProvider);
  }
}

/// Dönem burada izlenmez, [RaporDonemiNotifier.sec] yenileme ister. İzlenseydi yeni rapor gelene
/// kadar eskisi ekrandan kalkardı.
final raporProvider = FutureProvider.autoDispose<RaporOzeti?>((ref) {
  ref.watch(kullaniciKimligiProvider);
  return ref
      .watch(raporRepositoryProvider)
      .rapor(ref.read(raporDonemiProvider));
});

/// E29. Her süzgecin listesi ayrıdır.
final kayitlarProvider = AsyncNotifierProvider.autoDispose
    .family<KayitlarNotifier, SayfaliListe<IslemKaydi>, KayitSuzgeci>(
      KayitlarNotifier.new,
    );

class KayitlarNotifier extends SayfaliNotifier<IslemKaydi> {
  KayitlarNotifier(this.suzgec);

  final KayitSuzgeci suzgec;

  @override
  int get sayfaBoyu => KayitRepository.sayfaBoyu;

  @override
  Future<List<IslemKaydi>> sayfa(int atla) =>
      ref.read(kayitRepositoryProvider).kayitlar(suzgec, atla: atla);
}
