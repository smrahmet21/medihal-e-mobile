import 'package:material_ui/material_ui.dart';

/// Detay sayfalarındaki isteğe bağlı başlıklı kutu.
class BolumKarti extends StatelessWidget {
  const BolumKarti({required this.child, this.baslik, super.key});

  final String? baslik;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (baslik case final baslik?)
            Semantics(
              header: true,
              child: Text(
                baslik,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          child,
        ],
      ),
    ),
  );
}
