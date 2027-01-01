import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/hatalar.dart';
import '../../providers/ihale_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/ihale_karti.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/uc_durum.dart';

/// E24
class TakipEttiklerimScreen extends ConsumerWidget {
  const TakipEttiklerimScreen({super.key});

  Future<void> _birak(
    BuildContext context,
    WidgetRef ref,
    String ihaleId,
  ) async {
    final mesajlar = ScaffoldMessenger.of(context);
    try {
      await ref.read(takipEttiklerimProvider.notifier).birak(ihaleId);
    } on UygulamaHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Takip ettiklerim')),
      body: UcDurum(
        durum: ref.watch(takipEttiklerimProvider),
        yenile: () => ref.invalidate(takipEttiklerimProvider),
        bosMu: (kayitlar) => kayitlar.isEmpty,
        bosDurum: BosDurum(
          mesaj: 'Takip ettiğiniz ihale yok. İhale sayfasındaki işarete dokunarak takip edebilirsiniz.',
          simge: Icons.bookmark_border,
          dugme: OutlinedButton(
            onPressed: () => context.go('/ihaleler'),
            child: const Text('İhalelere git'),
          ),
        ),
        icerik: (kayitlar) => KartListesi(
          yenile: () => ref.refresh(takipEttiklerimProvider.future),
          gruplar: [
            (
              baslik: null,
              kartlar: [
                for (final (:ihale, :teklifUyarisi) in kayitlar)
                  IhaleKarti(
                    key: ValueKey(ihale.id),
                    ihale,
                    uyari: teklifUyarisi ? 'Teklif vermediniz' : null,
                    alt: Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                        child: TextButton.icon(
                          onPressed: () => _birak(context, ref, ihale.id),
                          icon: const Icon(Icons.bookmark_remove_outlined),
                          label: const Text('Takibi bırak'),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
