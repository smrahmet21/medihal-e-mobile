import 'package:material_ui/material_ui.dart';

/// Detay sayfasının altında sabit duran düğmeler.
class AltIslemler extends StatelessWidget {
  const AltIslemler({required this.dugmeler, this.mesaj, super.key});

  final List<Widget> dugmeler;

  /// Düğmenin neden orada olduğunu veya neden olmadığını söyleyen cümle.
  final String? mesaj;

  @override
  Widget build(BuildContext context) {
    if (dugmeler.isEmpty && mesaj == null) {
      // Düğme yokken de içerik telefonun gezinme çubuğunun üstünde biter.
      return const SafeArea(child: SizedBox.shrink());
    }
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (mesaj case final mesaj?)
                Text(mesaj, textAlign: TextAlign.center),
              // Yan yana sığmayan düğmeler alt alta geçer.
              if (dugmeler.isNotEmpty)
                OverflowBar(
                  spacing: 12,
                  overflowSpacing: 8,
                  overflowAlignment: OverflowBarAlignment.center,
                  children: dugmeler,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
