import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/hatalar.dart';
import 'oturum_provider.dart';

/// Yüklenen sayfalar tek listede durur.
typedef SayfaliListe<T> = ({
  List<T> kayitlar,
  bool devamiVar,

  /// Son denemede devamı okunamadıysa doludur, yüklenenler listede kalır.
  Object? devamHatasi,
});

/// Uzun listelerin ortak davranışı. Sonraki sayfayı ekrandaki `DevamGostergesi` ister.
abstract class SayfaliNotifier<T> extends AsyncNotifier<SayfaliListe<T>> {
  int get sayfaBoyu;

  Future<List<T>> sayfa(int atla);

  @override
  Future<SayfaliListe<T>> build() async {
    ref.watch(kullaniciKimligiProvider);
    return _ekle(const [], await sayfa(0));
  }

  Future<void> devaminiYukle() async {
    final yuklenen = state.requireValue.kayitlar;
    // Beklerken liste yenilendiyse gelen sayfa artık eskisinin devamıdır.
    bool gecerli() => ref.mounted && identical(state.value?.kayitlar, yuklenen);

    state = AsyncData((kayitlar: yuklenen, devamiVar: true, devamHatasi: null));
    try {
      final yeni = await sayfa(yuklenen.length);
      if (gecerli()) state = AsyncData(_ekle(yuklenen, yeni));
    } on UygulamaHatasi catch (hata) {
      if (gecerli()) {
        state = AsyncData((
          kayitlar: yuklenen,
          devamiVar: true,
          devamHatasi: hata,
        ));
      }
    }
  }

  SayfaliListe<T> _ekle(List<T> onceki, List<T> yeni) => (
    kayitlar: [...onceki, ...yeni],
    devamiVar: yeni.length == sayfaBoyu,
    devamHatasi: null,
  );
}
