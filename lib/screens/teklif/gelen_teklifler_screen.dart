import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../models/ihale_detayi.dart';
import '../../models/ihale_durumu.dart';
import '../../models/rol.dart';
import '../../models/teklif.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/oturum_provider.dart';
import '../../providers/teklif_provider.dart';
import '../../widgets/alt_islemler.dart';
import '../../widgets/bolum_karti.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/teklif_karti.dart';
import '../../widgets/uc_durum.dart';

/// E17
class GelenTekliflerScreen extends ConsumerStatefulWidget {
  const GelenTekliflerScreen({required this.ihaleId, super.key});

  final String ihaleId;

  @override
  ConsumerState<GelenTekliflerScreen> createState() =>
      _GelenTekliflerScreenState();
}

class _GelenTekliflerScreenState extends ConsumerState<GelenTekliflerScreen> {
  var _sira = TeklifSirasi.fiyat;

  Future<void> _yenile() {
    ref.invalidate(ihaleDetayiProvider(widget.ihaleId));
    return ref.refresh(gelenTekliflerProvider(widget.ihaleId).future);
  }

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(gelenTekliflerProvider(widget.ihaleId));
    final kazananSecilebilir = ref
        .watch(ihaleDugmeleriProvider(widget.ihaleId))
        .contains(IhaleDugmesi.kazananSec);
    return Scaffold(
      appBar: AppBar(title: const Text('Gelen Teklifler')),
      body: UcDurum(
        durum: durum,
        yenile: _yenile,
        icerik: (veri) => switch (_engel(veri)) {
          final mesaj? => BosDurum(key: const ValueKey('engel'), mesaj: mesaj),
          null => _liste(veri),
        },
      ),
      bottomNavigationBar: AltIslemler(
        dugmeler: [
          if (durum.gosterilir && kazananSecilebilir)
            FilledButton(
              onPressed: () =>
                  context.push('/ihaleler/${widget.ihaleId}/kazanan'),
              child: const Text('Kazananı seç'),
            ),
        ],
      ),
    );
  }

  /// Liste yerine gösterilecek açıklama.
  String? _engel(GelenTeklifler veri) {
    final ihale = veri.ihale.ihale;
    final son = ihale.sonTarih;
    return switch (ihale.durum) {
      IhaleDurumu.iptal =>
        'İhale iptal edildiği için teklifler açılmaz.', // G19
      // Veritabanı başka kurumun teklif listesini boş döndürür, "teklif yok" demek yanlış olurdu.
      _
          when ref.watch(rolumProvider) == Rol.kurum &&
              ihale.kurumId != ref.watch(kurulusIdProvider) =>
        'Teklifleri yalnızca ihaleyi açan kurum görebilir.', // G15
      IhaleDurumu.yakinda || IhaleDurumu.acik =>
        'Teklifler ${tarihYaz(DateTime(son.year, son.month, son.day + 1))} günü açılacak.', // G15
      IhaleDurumu.kapali when veri.teklifler.isEmpty =>
        'Bu ihaleye teklif verilmedi.',
      IhaleDurumu.kapali => null,
    };
  }

  Widget _liste(GelenTeklifler veri) {
    final (:ihale, :teklifler, :sonuc) = veri;
    final enDusuk = TeklifSirasi.fiyat
        .sirala(teklifler)
        .first
        .teklif
        .birimFiyatKurus;
    return KartListesi(
      yenile: _yenile,
      ust: [
        Text(
          ihale.ihale.baslik,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (sonuc != null)
          BolumKarti(
            baslik: 'Seçim gerekçesi',
            child: Text('${sonuc.gerekce}\n\n${zamanYaz(sonuc.secildi)}'),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            const Text('Sıralama'),
            SegmentedButton<TeklifSirasi>(
              showSelectedIcon: false,
              segments: [
                for (final sira in TeklifSirasi.values)
                  ButtonSegment(value: sira, label: Text(sira.ad)),
              ],
              selected: {_sira},
              onSelectionChanged: (secilen) =>
                  setState(() => _sira = secilen.single),
            ),
          ],
        ),
      ],
      gruplar: [
        (
          baslik: null,
          kartlar: [
            for (final gelen in _sira.sirala(teklifler))
              TeklifKarti(
                teklif: gelen.teklif,
                baslik: gelen.teklif.firmaAdi,
                bilgiler: [
                  'Teslim süresi: ${gelen.teklif.teslimMetni}',
                  ?gelen.sartOzeti,
                ],
                etiketler: [
                  if (gelen.teklif.id == sonuc?.teklifId)
                    const KazananEtiketi(),
                  if (gelen.teklif.birimFiyatKurus == enDusuk)
                    const BilgiEtiketi('En düşük fiyat'),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
