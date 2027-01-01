import 'package:material_ui/material_ui.dart';

import '../core/tema.dart';

/// Büyük sayı ve ne olduğunu söyleyen başlık.
class SayiKarti extends StatelessWidget {
  const SayiKarti({
    required this.baslik,
    required this.deger,
    this.altBilgi,
    this.vurgulu = false,
    this.dokununca,
    super.key,
  });

  final String baslik;
  final String deger;
  final String? altBilgi;

  /// Kullanıcıdan iş bekleyen sayı.
  final bool vurgulu;
  final VoidCallback? dokununca;

  @override
  Widget build(BuildContext context) {
    final yazi = Theme.of(context).textTheme;
    final renk = vurgulu ? DurumRenkleri.of(context).yakinda : null;
    return Card(
      color: renk?.zemin,
      clipBehavior: Clip.antiAlias,
      child: MergeSemantics(
        child: InkWell(
          onTap: dokununca,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deger,
                  style: yazi.headlineMedium?.copyWith(
                    color: renk?.yazi,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(baslik, style: TextStyle(color: renk?.yazi)),
                if (altBilgi case final altBilgi?)
                  Text(
                    altBilgi,
                    style: yazi.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Telefonda ikişer, 600 dp ve üstünde dörder dizer. Satırda tek kalan kart satırı doldurur.
class SayiIzgarasi extends StatelessWidget {
  const SayiIzgarasi(this.kartlar, {super.key});

  final List<Widget> kartlar;

  @override
  Widget build(BuildContext context) {
    final sutun = MediaQuery.sizeOf(context).width >= 600 ? 4 : 2;
    return Column(
      spacing: 12,
      children: [
        for (var i = 0; i < kartlar.length; i += sutun)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final kart in kartlar.skip(i).take(sutun))
                  Expanded(child: kart),
              ],
            ),
          ),
      ],
    );
  }
}
