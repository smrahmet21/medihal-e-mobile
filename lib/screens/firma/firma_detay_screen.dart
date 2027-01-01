import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/firma.dart';
import '../../providers/firma_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/urun_karti.dart';

/// E09: telefon, e-posta ve vergi numarası gösterilmez, sunucudan da istenmez.
class FirmaDetayScreen extends ConsumerWidget {
  const FirmaDetayScreen({required this.firmaId, super.key});

  final String firmaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saglayici = firmaDetayiProvider(firmaId);
    return Scaffold(
      appBar: AppBar(title: const Text('Firma Detayı')),
      body: UcDurum(
        durum: ref.watch(saglayici),
        yenile: () => ref.invalidate(saglayici),
        icerik: (detay) => KartListesi(
          yenile: () => ref.refresh(saglayici.future),
          ust: [
            _Tanitim(detay.firma),
            if (detay.urunler.isEmpty)
              const BosDurum(mesaj: 'Bu firma henüz ürün eklemedi.'),
          ],
          gruplar: urunGruplari(detay.urunler),
        ),
      ),
    );
  }
}

class _Tanitim extends StatelessWidget {
  const _Tanitim(this.firma);

  final Firma firma;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final soluk = tema.colorScheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(firma.ad, style: tema.textTheme.titleLarge),
            Row(
              spacing: 4,
              children: [
                Icon(Icons.place_outlined, size: 20, color: soluk),
                Expanded(
                  child: Text(firma.sehirAdi, style: TextStyle(color: soluk)),
                ),
              ],
            ),
            if (firma.tanitim.isNotEmpty) Text(firma.tanitim),
          ],
        ),
      ),
    );
  }
}
