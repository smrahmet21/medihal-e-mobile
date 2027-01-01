import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/tema.dart';
import '../../models/rapor.dart';
import '../../providers/rapor_provider.dart';
import '../../widgets/bolum_karti.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/cubuk_grafik.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/sayi_karti.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/uygulama_iskeleti.dart';

/// E30
class RaporlarScreen extends ConsumerWidget {
  const RaporlarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secili = ref.watch(raporDonemiProvider);
    final rapor = ref.watch(raporProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Raporlar'),
        actions: const [BildirimZili()],
      ),
      body: KartListesi(
        yenile: () => ref.refresh(raporProvider.future),
        ust: [
          Wrap(
            spacing: 8,
            children: [
              for (final donem in RaporDonemi.values)
                ChoiceChip(
                  label: Text(donem.ad),
                  selected: donem == secili,
                  onSelected: (_) =>
                      ref.read(raporDonemiProvider.notifier).sec(donem),
                ),
            ],
          ),
          // Yeni dönemin raporu gelene kadar eskisi ekranda kalır.
          if (rapor.isRefreshing)
            const LinearProgressIndicator(semanticsLabel: 'Yenileniyor'),
          UcDurum(
            durum: rapor,
            yenile: () => ref.invalidate(raporProvider),
            bosMu: (ozet) => ozet == null || ozet.toplamIhale == 0,
            bosDurum: const BosDurum(
              mesaj: 'Bu dönemde ihale yok.',
              simge: Icons.bar_chart_outlined,
            ),
            icerik: (ozet) => _Rapor(ozet!),
          ),
        ],
        gruplar: const [],
      ),
    );
  }
}

class _Rapor extends StatelessWidget {
  const _Rapor(this.ozet);

  final RaporOzeti ozet;

  @override
  Widget build(BuildContext context) {
    final yuzde = ozet.sonuclanmaYuzdesi;
    final ortalama = ozet.ortalamaTeklifSayisi;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SayiIzgarasi([
          SayiKarti(
            baslik: 'Toplam ihale',
            deger: sayiYaz(ozet.toplamIhale),
            altBilgi: [
              for (final MapEntry(key: durum, value: sayi)
                  in ozet.durumaGore.entries)
                if (sayi > 0) '${sayiYaz(sayi)} ${turkceKucult(durum.ad)}',
            ].join(', '),
          ),
          SayiKarti(
            baslik: 'Sonuçlanan ihale',
            deger: yuzde == null ? '-' : '%$yuzde',
            altBilgi:
                'Kapanan ${sayiYaz(ozet.kapananIhale)} ihale içinde '
                '${sayiYaz(ozet.sonuclananIhale)}',
          ),
          SayiKarti(
            baslik: 'Ortalama teklif',
            deger: ortalama == null ? '-' : ondalikYaz(ortalama),
            altBilgi: 'Kapanmış ihale başına',
          ),
        ]),
        BolumKarti(
          baslik: 'Kategoriye göre',
          child: CubukGrafik([
            for (final (:ad, :renk, :sayi) in ozet.kategoriyeGore)
              (ad: ad, deger: sayi, renk: Renkler.koddan(renk)),
          ]),
        ),
        BolumKarti(
          baslik: 'Aya göre',
          child: CubukGrafik([
            for (final (:ay, :sayi) in ozet.ayaGore)
              (ad: ayYaz(ay), deger: sayi, renk: null),
          ]),
        ),
      ],
    );
  }
}
