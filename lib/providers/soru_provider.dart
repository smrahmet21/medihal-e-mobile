import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/yetkiler.dart';
import '../models/ihale_durumu.dart';
import '../models/ihale_sorusu.dart';
import '../models/oturum.dart';
import '../repositories/soru_repository.dart';
import 'ana_sayfa_provider.dart';
import 'ihale_provider.dart';
import 'oturum_provider.dart';

/// E07
final sorularProvider = AsyncNotifierProvider.autoDispose
    .family<SorularNotifier, List<IhaleSorusu>, String>(SorularNotifier.new);

class SorularNotifier extends AsyncNotifier<List<IhaleSorusu>> {
  SorularNotifier(this.ihaleId);

  final String ihaleId;

  @override
  Future<List<IhaleSorusu>> build() {
    ref.watch(kullaniciKimligiProvider);
    return ref.watch(soruRepositoryProvider).sorular(ihaleId);
  }

  Future<void> sor(String soru) =>
      _gonder(() => ref.read(soruRepositoryProvider).sor(ihaleId, soru));

  Future<void> yanitla(String soruId, String yanit) =>
      _gonder(() => ref.read(soruRepositoryProvider).yanitla(soruId, yanit));

  /// Hatada da yenilenir: ihale bu arada kapanmış veya soru başka cihazda yanıtlanmış olabilir.
  Future<void> _gonder(Future<void> Function() istek) async {
    try {
      await istek();
    } finally {
      if (ref.mounted) {
        ref
          ..invalidateSelf()
          ..invalidate(ihaleDetayiProvider(ihaleId))
          ..anaSayfayiYenile();
      }
    }
  }
}

typedef SoruIzni = ({bool sorabilir, bool yanitlayabilir});

/// Soru da yanıt da yalnızca ihale açıkken gönderilir (G24).
final soruIzniProvider = Provider.autoDispose.family<SoruIzni, String>((
  ref,
  ihaleId,
) {
  final oturum = ref.watch(oturumProvider).value;
  final ihale = ref.watch(ihaleDetayiProvider(ihaleId)).value?.ihale;
  if (oturum is! OturumAcik || ihale?.durum != IhaleDurumu.acik) {
    return (sorabilir: false, yanitlayabilir: false);
  }
  return (
    sorabilir: oturum.yetkiler.contains(Yetki.soruSor),
    yanitlayabilir:
        oturum.yetkiler.contains(Yetki.soruYanitla) &&
        ihale!.kurumId == oturum.kurulusId,
  );
});
