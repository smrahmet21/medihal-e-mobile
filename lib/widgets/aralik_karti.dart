import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/bicim.dart';
import '../models/ihale.dart';
import '../models/teklif_araligi.dart';
import 'bolum_karti.dart';
import 'hata_kutusu.dart';
import 'uc_durum.dart';

/// Geçmiş ihalelerden hesaplanan fiyat önerisi (G17). Hatası formu etkilemez.
class AralikKarti extends StatelessWidget {
  const AralikKarti({
    required this.durum,
    required this.ihale,
    required this.yenile,
    super.key,
  });

  final AsyncValue<TeklifAraligi?> durum;
  final Ihale ihale;
  final VoidCallback yenile;

  @override
  Widget build(BuildContext context) => BolumKarti(
    baslik: 'Önerilen teklif aralığı',
    child: switch (durum) {
      _ when durum.gosterilir => switch (durum.value) {
        null => const Text('Bu ürün için yeterli geçmiş teklif yok.'),
        final aralik => _Aralik(
          key: const ValueKey('aralik'),
          aralik: aralik,
          ihale: ihale,
        ),
      },
      AsyncError(:final error) => HataKutusu(hata: error, yenile: yenile),
      _ => const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Teklif aralığı yükleniyor',
        ),
      ),
    },
  );
}

class _Aralik extends StatelessWidget {
  const _Aralik({required this.aralik, required this.ihale, super.key});

  final TeklifAraligi aralik;
  final Ihale ihale;

  @override
  Widget build(BuildContext context) {
    final degerler = [
      (ad: 'Alt', kurus: aralik.altKurus),
      (ad: 'Orta', kurus: aralik.ortaKurus),
      (ad: 'Üst', kurus: aralik.ustKurus),
    ];
    final soluk = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        LayoutBuilder(
          builder: (context, alan) {
            // Büyütülmüş yazıda da üç tutar yan yana sığmalıdır, sığmıyorsa alt alta dizilir.
            final yanYana =
                alan.maxWidth >= MediaQuery.textScalerOf(context).scale(450);
            return yanYana
                ? Row(
                    spacing: 12,
                    children: [
                      for (final (:ad, :kurus) in degerler)
                        Expanded(
                          child: MergeSemantics(
                            child: Column(
                              children: [
                                Text(ad, style: soluk),
                                _toplam(context, kurus),
                                Text(_birim(kurus), style: soluk),
                              ],
                            ),
                          ),
                        ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      for (final (:ad, :kurus) in degerler)
                        MergeSemantics(
                          child: Row(
                            spacing: 12,
                            children: [
                              Expanded(child: Text(ad)),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  _toplam(context, kurus),
                                  Text(_birim(kurus), style: soluk),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
          },
        ),
        Text(
          '${ihale.urunAdi} için son 12 ayda kapanan ihalelerdeki ${aralik.teklifSayisi} teklife göre '
          'hesaplandı. Bu bir öneridir, farklı bir fiyat verebilirsiniz.',
          style: soluk,
        ),
      ],
    );
  }

  Widget _toplam(BuildContext context, int kurus) => Text(
    paraYaz(kurus * ihale.miktar),
    style: Theme.of(context).textTheme.titleMedium,
  );

  String _birim(int kurus) => '${paraYaz(kurus)} / ${ihale.birim}';
}
