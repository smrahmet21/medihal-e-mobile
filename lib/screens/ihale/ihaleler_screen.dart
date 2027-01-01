import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/ihale.dart';
import '../../models/ihale_durumu.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/katalog_provider.dart';
import '../../widgets/arama_kutusu.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/hata_kutusu.dart';
import '../../widgets/ihale_karti.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/suzgec_alani.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/uygulama_iskeleti.dart';

/// E05
class IhalelerScreen extends ConsumerStatefulWidget {
  const IhalelerScreen({super.key});

  @override
  ConsumerState<IhalelerScreen> createState() => _IhalelerScreenState();
}

class _IhalelerScreenState extends ConsumerState<IhalelerScreen> {
  final _arama = TextEditingController();
  Timer? _bekleyenArama;
  IhaleSuzgeci _suzgec = varsayilanSuzgec;

  @override
  void dispose() {
    _bekleyenArama?.cancel();
    _arama.dispose();
    super.dispose();
  }

  /// Her harfte istek gitmesin diye yazmanın durması beklenir.
  void _aramaDegisti() {
    _bekleyenArama?.cancel();
    _bekleyenArama = Timer(
      const Duration(milliseconds: 400),
      () => _suz(_suzgec),
    );
  }

  /// Yazılmış ama daha aranmamış kelime de uygulanır.
  void _suz(IhaleSuzgeci yeni) => setState(() {
    _bekleyenArama?.cancel();
    _suzgec = (
      kelime: _arama.text.trim(),
      durum: yeni.durum,
      kategoriId: yeni.kategoriId,
      sehirId: yeni.sehirId,
    );
  });

  void _temizle() => setState(() {
    _bekleyenArama?.cancel();
    _arama.clear();
    _suzgec = varsayilanSuzgec;
  });

  @override
  Widget build(BuildContext context) {
    final saglayici = ihalelerProvider(_suzgec);
    final durum = ref.watch(saglayici);
    final sayfalar = durum.gosterilen;
    return Scaffold(
      appBar: AppBar(
        title: const Text('İhaleler'),
        actions: const [BildirimZili()],
      ),
      body: KartListesi(
        yenile: () {
          ref
            ..invalidate(kategorilerProvider)
            ..invalidate(sehirlerProvider);
          return ref.refresh(saglayici.future);
        },
        ust: [
          AramaKutusu(
            etiket: 'İhale ara',
            kontrolcu: _arama,
            degisti: _aramaDegisti,
          ),
          _Suzgecler(suzgec: _suzgec, suz: _suz, temizle: _temizle),
          UcDurum(
            durum: durum,
            yenile: () => ref.invalidate(saglayici),
            bosMu: (sayfalar) => sayfalar.ihaleler.isEmpty,
            bosDurum: _suzgec == varsayilanSuzgec
                ? const BosDurum(mesaj: 'Şu anda açık ihale yok.')
                : BosDurum(
                    mesaj: 'Bu süzgeçlere uyan ihale yok.',
                    simge: Icons.search_off,
                    dugme: OutlinedButton(
                      onPressed: _temizle,
                      child: const Text('Süzgeçleri temizle'),
                    ),
                  ),
            // Kartlar aşağıda, yalnızca ekrana girince çizilir.
            icerik: (_) => const SizedBox.shrink(),
          ),
        ],
        gruplar: [
          (
            baslik: null,
            kartlar: [
              for (final ihale in sayfalar?.ihaleler ?? const <Ihale>[])
                IhaleKarti(ihale),
            ],
          ),
        ],
        alt: [
          if (sayfalar != null && sayfalar.devamiVar)
            _Devami(
              // Her sayfadan sonra yeni bir gösterge çizilir, ekrana girince sıradakini ister.
              key: ValueKey((_suzgec, sayfalar.ihaleler.length)),
              suzgec: _suzgec,
              hata: sayfalar.devamHatasi,
            ),
        ],
      ),
    );
  }
}

class _Suzgecler extends ConsumerWidget {
  const _Suzgecler({
    required this.suzgec,
    required this.suz,
    required this.temizle,
  });

  final IhaleSuzgeci suzgec;
  final ValueChanged<IhaleSuzgeci> suz;
  final VoidCallback temizle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bu listeler okunamazsa arama ve durum süzgeci yine çalışır.
    final kategoriler = ref.watch(kategorilerProvider).value ?? const [];
    final sehirler = ref.watch(sehirlerProvider).value ?? const [];
    final (:kelime, :durum, :kategoriId, :sehirId) = suzgec;
    final etkin = [
      durum != varsayilanSuzgec.durum,
      kategoriId != null,
      sehirId != null,
    ].where((etkin) => etkin).length;

    final hucreler = [
      SuzgecAlani(
        etiket: 'Durum',
        secenekler: {for (final d in IhaleDurumu.values) d: d.ad},
        secili: durum,
        secildi: (yeni) => suz((
          kelime: kelime,
          durum: yeni,
          kategoriId: kategoriId,
          sehirId: sehirId,
        )),
      ),
      SuzgecAlani(
        etiket: 'Kategori',
        secenekler: {for (final k in kategoriler) k.id: k.ad},
        secili: kategoriId,
        secildi: (yeni) => suz((
          kelime: kelime,
          durum: durum,
          kategoriId: yeni,
          sehirId: sehirId,
        )),
      ),
      SuzgecAlani(
        etiket: 'Şehir',
        secenekler: {for (final s in sehirler) s.id: s.ad},
        secili: sehirId,
        secildi: (yeni) => suz((
          kelime: kelime,
          durum: durum,
          kategoriId: kategoriId,
          sehirId: yeni,
        )),
      ),
      etkin == 0
          ? const SizedBox.shrink()
          : TextButton(onPressed: temizle, child: Text('Temizle ($etkin)')),
    ];
    final sutun = MediaQuery.sizeOf(context).width >= 600 ? 4 : 2;
    return Column(
      spacing: 12,
      children: [
        for (var i = 0; i < hucreler.length; i += sutun)
          Row(
            spacing: 12,
            children: [
              for (final hucre in hucreler.skip(i).take(sutun))
                Expanded(child: hucre),
            ],
          ),
      ],
    );
  }
}

class _Devami extends ConsumerStatefulWidget {
  const _Devami({required this.suzgec, required this.hata, super.key});

  final IhaleSuzgeci suzgec;
  final Object? hata;

  @override
  ConsumerState<_Devami> createState() => _DevamiState();
}

class _DevamiState extends ConsumerState<_Devami> {
  @override
  void initState() {
    super.initState();
    // Sağlayıcı ekran çizilirken değiştirilemez.
    if (widget.hata == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _yukle());
    }
  }

  void _yukle() {
    if (!mounted) return;
    unawaited(
      ref.read(ihalelerProvider(widget.suzgec).notifier).devaminiYukle(),
    );
  }

  @override
  Widget build(BuildContext context) => widget.hata == null
      ? const Padding(
          padding: EdgeInsets.all(16),
          child: Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Devamı yükleniyor',
            ),
          ),
        )
      : HataKutusu(hata: widget.hata!, yenile: _yukle);
}
