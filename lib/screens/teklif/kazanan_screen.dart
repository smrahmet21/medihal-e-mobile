import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/dogrulama.dart';
import '../../models/ihale_detayi.dart';
import '../../models/teklif.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/teklif_provider.dart';
import '../../widgets/bolum_karti.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/secim_alani.dart';
import '../../widgets/uc_durum.dart';

/// E18. Seçim yapılınca `true` ile kapanır.
class KazananScreen extends ConsumerStatefulWidget {
  const KazananScreen({required this.ihaleId, super.key});

  final String ihaleId;

  @override
  ConsumerState<KazananScreen> createState() => _KazananScreenState();
}

class _KazananScreenState extends ConsumerState<KazananScreen> {
  /// Seçimden sonra veri yenilenir, sayfa kapanırken form yerinde kalsın diye saklanır.
  GelenTeklifler? _acilan;

  @override
  Widget build(BuildContext context) {
    final saglayici = gelenTekliflerProvider(widget.ihaleId);
    final durum = ref.watch(saglayici);
    final secilebilir = ref
        .watch(ihaleDugmeleriProvider(widget.ihaleId))
        .contains(IhaleDugmesi.kazananSec);
    if (durum.gosterilen case final veri? when secilebilir) _acilan ??= veri;
    final acilan = _acilan;
    return Scaffold(
      appBar: AppBar(title: const Text('Kazanan Seçimi')),
      body: acilan != null
          ? _KazananFormu(acilan)
          : UcDurum(
              durum: durum,
              yenile: () => ref
                ..invalidate(ihaleDetayiProvider(widget.ihaleId))
                ..invalidate(saglayici),
              icerik: (_) => const BosDurum(
                mesaj: 'Bu ihale için kazanan seçilemez.',
              ), // G16
            ),
    );
  }
}

class _KazananFormu extends ConsumerStatefulWidget {
  const _KazananFormu(this.veri);

  final GelenTeklifler veri;

  @override
  ConsumerState<_KazananFormu> createState() => _KazananFormuState();
}

class _KazananFormuState extends ConsumerState<_KazananFormu> {
  late final _teklifler = TeklifSirasi.fiyat.sirala(widget.veri.teklifler);
  final _gerekce = TextEditingController();
  Teklif? _secilen;

  @override
  void dispose() {
    _gerekce.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    await ref
        .read(gelenTekliflerProvider(widget.veri.ihale.ihale.id).notifier)
        .kazananSec(teklifId: _secilen!.id, gerekce: _gerekce.text.trim());
    if (mounted) formuKapat(context, 'Kazanan seçildi.', sonuc: true);
  }

  @override
  Widget build(BuildContext context) => FormSayfasi(
    gonderMetni: 'Kazananı seç',
    gonder: _gonder,
    onay: () => OnayPenceresi(
      baslik: '${_secilen!.firmaAdi} kazansın mı?',
      mesaj: 'Bu seçim değiştirilemez.', // G16
      onayMetni: 'Kazananı seç',
    ),
    alanlar: [
      BolumKarti(
        baslik: widget.veri.ihale.ihale.baslik,
        child: SecimAlani<Teklif>(
          onChanged: (teklif) => _secilen = teklif,
          bosMesaji: 'Kazanan teklifi seçin.',
          secenekler: [
            for (final gelen in _teklifler)
              (
                deger: gelen.teklif,
                baslik: gelen.teklif.firmaAdi,
                aciklama: [
                  '${gelen.teklif.birimFiyatMetni}, toplam ${paraYaz(gelen.teklif.toplamKurus)}',
                  'Teslim süresi: ${gelen.teklif.teslimMetni}',
                  ?gelen.sartOzeti,
                ].join('\n'),
              ),
          ],
        ),
      ),
      TextFormField(
        key: const ValueKey('gerekce'),
        controller: _gerekce,
        textCapitalization: TextCapitalization.sentences,
        minLines: 3,
        maxLines: 8,
        validator: Dogrulama.gerekce,
        decoration: const InputDecoration(
          labelText: 'Gerekçe',
          helperText: '10-500 karakter. Kurumunuz ve denetçiler görür, firmalar görmez.',
          helperMaxLines: 2,
        ),
      ),
    ],
  );
}
