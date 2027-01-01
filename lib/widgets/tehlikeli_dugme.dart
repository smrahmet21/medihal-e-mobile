import 'package:material_ui/material_ui.dart';

/// Silme ve iptal gibi geri alınamayan işlemlerin düğmesi. Onay penceresini çağıran ekran açar.
class TehlikeliDugme extends StatelessWidget {
  const TehlikeliDugme({
    required this.onPressed,
    required this.child,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final renk = Theme.of(context).colorScheme.error;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: renk,
        side: BorderSide(color: renk),
      ),
      onPressed: onPressed,
      child: child,
    );
  }
}
