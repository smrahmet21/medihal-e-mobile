import 'package:material_ui/material_ui.dart';

import '../widgets/bos_durum.dart';
import '../widgets/uygulama_iskeleti.dart';

/// Ekranı daha yazılmamış adresin yerinde durur, modülü yazılınca yerini ona bırakır.
class GeciciScreen extends StatelessWidget {
  const GeciciScreen(this.ad, {this.sekme = false, super.key});

  final String ad;
  final bool sekme;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(ad),
        actions: [if (sekme) const BildirimZili()],
      ),
      body: BosDurum(
        mesaj: '$ad ekranı daha yazılmadı.',
        simge: Icons.construction,
      ),
    );
  }
}
