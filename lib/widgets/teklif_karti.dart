import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/bicim.dart';
import '../models/teklif.dart';

/// Tekliflerim ve Gelen Teklifler listelerindeki teklif. Dokununca Teklif Detayı açılır.
class TeklifKarti extends StatelessWidget {
  const TeklifKarti({
    required this.teklif,
    required this.baslik,
    required this.bilgiler,
    this.etiketler = const [],
    super.key,
  });

  final Teklif teklif;
  final String baslik;

  /// Fiyatın altındaki satırlar.
  final List<String> bilgiler;
  final List<Widget> etiketler;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final soluk = tema.textTheme.bodyMedium?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey(teklif.id),
        onTap: () => context.push('/teklifler/${teklif.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Text(
                baslik,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tema.textTheme.titleMedium,
              ),
              Text(
                '${teklif.birimFiyatMetni}, toplam ${paraYaz(teklif.toplamKurus)}',
                style: tema.textTheme.bodyLarge,
              ),
              for (final bilgi in bilgiler) Text(bilgi, style: soluk),
              if (etiketler.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(spacing: 8, runSpacing: 6, children: etiketler),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
