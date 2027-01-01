import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/ihale.dart';
import 'etiketler.dart';
import 'urun_gorseli.dart';

/// Listelerdeki ihale. Dokununca İhale Detayı açılır.
class IhaleKarti extends StatelessWidget {
  const IhaleKarti(this.ihale, {this.uyari, this.alt, super.key});

  final Ihale ihale;

  /// Durumun yanındaki uyarı, örneğin "Sonuç bekliyor".
  final String? uyari;

  /// Kartın altındaki düğme.
  final Widget? alt;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final soluk = tema.textTheme.bodyMedium?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            key: ValueKey(ihale.id),
            onTap: () => context.push('/ihaleler/${ihale.id}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  UrunGorseli(
                    gorsel: ihale.gorsel,
                    renk: ihale.kategoriRengi,
                    genislik: 72,
                    yukseklik: 72,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          ihale.baslik,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tema.textTheme.titleMedium,
                        ),
                        Text(
                          ihale.kurumAdi,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: soluk,
                        ),
                        Text(
                          '${ihale.urunAdi}, ${ihale.miktarMetni}',
                          style: tema.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            DurumEtiketi(ihale.durum),
                            if (uyari case final uyari?) UyariEtiketi(uyari),
                            Text(ihale.zamanMetni, style: soluk),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ?alt,
        ],
      ),
    );
  }
}
