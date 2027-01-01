import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/katalog_provider.dart';
import '../../providers/urun_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/urun_karti.dart';

/// E19
class UrunlerimScreen extends ConsumerWidget {
  const UrunlerimScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ürünlerim')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/urunlerim/yeni'),
        icon: const Icon(Icons.add),
        label: const Text('Ürün ekle'),
      ),
      body: UcDurum(
        durum: ref.watch(urunlerimProvider),
        yenile: () => ref.invalidate(urunlerimProvider),
        bosMu: (urunler) => urunler.isEmpty,
        bosDurum: const BosDurum(
          mesaj: 'Henüz ürün eklemediniz. Teklif vermek için en az bir ürün ekleyin.',
        ),
        icerik: (urunler) => KartListesi(
          altBosluk: KartListesi.dugmePayi,
          yenile: () {
            ref.invalidate(kategorilerProvider);
            return ref.refresh(urunlerimProvider.future);
          },
          gruplar: urunGruplari(
            urunler,
            ac: (urun) => context.push('/urunlerim/${urun.id}'),
          ),
        ),
      ),
    );
  }
}
