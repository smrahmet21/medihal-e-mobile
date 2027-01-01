import 'package:material_ui/material_ui.dart';

/// Neden boş olduğunu söyler, varsa sonraki adımın düğmesini gösterir.
class BosDurum extends StatelessWidget {
  const BosDurum({
    required this.mesaj,
    this.simge = Icons.inbox_outlined,
    this.dugme,
    super.key,
  });

  final String mesaj;
  final IconData simge;
  final Widget? dugme;

  @override
  Widget build(BuildContext context) {
    final soluk = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Icon(simge, size: 48, color: soluk),
            Text(
              mesaj,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: soluk),
            ),
            ?dugme,
          ],
        ),
      ),
    );
  }
}
