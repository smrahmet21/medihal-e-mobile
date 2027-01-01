import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'hata_kutusu.dart';

extension GosterilenVeri<T> on AsyncValue<T> {
  /// Ekranda durabilecek veri, yoksa `null`. Kartları [UcDurum] dışında çizilen listeler de kullanır.
  ///
  /// Aynı veri yenileniyorsa eskisi ekranda kalır. Süzgeç veya kullanıcı değiştiyse ([isReloading])
  /// eldeki veri artık başka bir şeye aittir, gösterilmez.
  T? get gosterilen => gosterilir ? value : null;

  bool get gosterilir => isLoading ? isRefreshing && hasValue : !hasError;
}

/// Yükleniyor, hata ve boş durumlarını gösterir, veri varsa [icerik] çizer (K1).
class UcDurum<T> extends StatelessWidget {
  const UcDurum({
    required this.durum,
    required this.yenile,
    required this.icerik,
    this.bosMu,
    this.bosDurum,
    super.key,
  }) : assert(
         (bosMu == null) == (bosDurum == null),
         'bosMu ve bosDurum birlikte verilir',
       );

  final AsyncValue<T> durum;
  final VoidCallback yenile;
  final Widget Function(T veri) icerik;
  final bool Function(T veri)? bosMu;
  final Widget? bosDurum;

  @override
  Widget build(BuildContext context) {
    if (!durum.gosterilir && durum.isLoading) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Yükleniyor'),
      );
    }
    if (!durum.gosterilir) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: HataKutusu(hata: durum.error!, yenile: yenile),
        ),
      );
    }
    final veri = durum.value as T;
    return bosMu != null && bosMu!(veri) ? bosDurum! : icerik(veri);
  }
}
