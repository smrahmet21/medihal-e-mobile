import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/hatalar.dart';
import '../../models/hesap_durumu.dart';
import '../../models/oturum.dart';
import '../../providers/oturum_provider.dart';
import '../../widgets/hata_kutusu.dart';

/// E03: onaysız veya askıdaki hesabın görebildiği tek ekran (G20).
class HesapDurumuScreen extends ConsumerWidget {
  const HesapDurumuScreen({super.key});

  Future<void> _yenile(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(oturumProvider.notifier).yenile();
    } on UygulamaHatasi {
      return; // Sağlayıcı hata durumuna geçer, mesaj ekrandaki kutuda görünür.
    }
    if (!context.mounted) return;
    if (ref.read(oturumProvider).value is OturumBekliyor) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hesabınız henüz onaylanmadı.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final oturum = ref.watch(oturumProvider);
    final hesap = oturum.value;
    // Onay gelince veya çıkışta yönlendirici bu ekranı kapatır.
    if (hesap is! OturumBekliyor) return const SizedBox.shrink();

    final tema = Theme.of(context);
    final askida = hesap.durum == HesapDurumu.askida;
    final not = hesap.not;
    return Scaffold(
      appBar: AppBar(title: const Text('Hesap Durumu')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  Icon(
                    askida ? Icons.block : Icons.hourglass_top,
                    size: 56,
                    color: tema.colorScheme.primary,
                  ),
                  Text(
                    askida
                        ? 'Hesabınız askıya alındı.'
                        : 'Hesabınız yönetici onayı bekliyor.',
                    textAlign: TextAlign.center,
                    style: tema.textTheme.titleLarge,
                  ),
                  if (not != null)
                    Text('Neden: $not', textAlign: TextAlign.center),
                  if (oturum.error case final hata? when !oturum.isLoading)
                    HataKutusu(hata: hata),
                  if (!askida)
                    FilledButton(
                      key: const ValueKey('yenile'),
                      onPressed: oturum.isLoading
                          ? null
                          : () => _yenile(context, ref),
                      child: Text(
                        oturum.isLoading ? 'Kontrol ediliyor' : 'Yenile',
                      ),
                    ),
                  OutlinedButton(
                    key: const ValueKey('cikis'),
                    onPressed: ref.read(oturumProvider.notifier).cikisYap,
                    child: const Text('Çıkış yap'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
