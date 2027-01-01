import 'package:material_ui/material_ui.dart';

import '../core/hatalar.dart';
import '../core/tema.dart';

/// Hata mesajı. Yeniden denemenin işe yarayabileceği hatalarda düğmesi de görünür.
class HataKutusu extends StatelessWidget {
  const HataKutusu({required this.hata, this.yenile, super.key});

  final Object hata;
  final VoidCallback? yenile;

  @override
  Widget build(BuildContext context) {
    final renk = DurumRenkleri.of(context).iptal;
    final cevrilen = hatayaCevir(hata);
    final denenebilir = switch (cevrilen) {
      BaglantiHatasi() || BeklenmeyenHata() => true,
      KuralHatasi() || YetkiHatasi() => false,
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: renk.zemin,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Icon(Icons.error_outline, color: renk.yazi),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      cevrilen.mesaj,
                      style: TextStyle(color: renk.yazi),
                    ),
                  ),
                ),
              ],
            ),
            if (denenebilir && yenile != null)
              TextButton(
                onPressed: yenile,
                style: TextButton.styleFrom(foregroundColor: renk.yazi),
                child: const Text('Yeniden dene'),
              ),
          ],
        ),
      ),
    );
  }
}
