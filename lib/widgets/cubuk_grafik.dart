import 'package:material_ui/material_ui.dart';

import '../core/bicim.dart';

/// [renk] verilmezse uygulamanın ana rengi kullanılır.
typedef Cubuk = ({String ad, int deger, Color? renk});

/// Yatay çubuklar: solda ad, sağda değer. En uzun çubuk en büyük değerdir.
/// Değer her zaman yazıyla da görünür, 0 ise çubuk çizilmez.
class CubukGrafik extends StatelessWidget {
  const CubukGrafik(this.cubuklar, {super.key});

  final List<Cubuk> cubuklar;

  @override
  Widget build(BuildContext context) {
    final enBuyuk = cubuklar.fold(0, (b, c) => c.deger > b ? c.deger : b);
    return Column(
      spacing: 8,
      children: [
        for (final cubuk in cubuklar)
          MergeSemantics(
            child: Row(
              spacing: 8,
              children: [
                Expanded(flex: 2, child: Text(cubuk.ad)),
                Expanded(
                  flex: 3,
                  child: cubuk.deger == 0
                      ? const SizedBox(height: 16)
                      : FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: cubuk.deger / enBuyuk,
                          child: Container(
                            height: 16,
                            decoration: BoxDecoration(
                              color:
                                  cubuk.renk ??
                                  Theme.of(context).colorScheme.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 32),
                  child: Text(
                    sayiYaz(cubuk.deger),
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
