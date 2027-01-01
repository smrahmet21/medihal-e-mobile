import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/oturum_provider.dart';
import '../widgets/bos_durum.dart';
import '../widgets/uygulama_iskeleti.dart';

/// Ekranı daha yazılmamış adresin yerinde durur, modülü yazılınca yerini ona bırakır.
/// Çıkış düğmesi, Ayarlar ekranı yazılana kadar hesaplar arasında geçebilmek içindir.
class GeciciScreen extends ConsumerWidget {
  const GeciciScreen(this.ad, {this.sekme = false, super.key});

  final String ad;
  final bool sekme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(ad),
        actions: [if (sekme) const BildirimZili()],
      ),
      body: BosDurum(
        mesaj: '$ad ekranı daha yazılmadı.',
        simge: Icons.construction,
        dugme: OutlinedButton(
          onPressed: ref.read(oturumProvider.notifier).cikisYap,
          child: const Text('Çıkış yap'),
        ),
      ),
    );
  }
}
