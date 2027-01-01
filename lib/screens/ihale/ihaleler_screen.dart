import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/ihale.dart';
import '../../models/ihale_durumu.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/katalog_provider.dart';
import '../../widgets/arama_kutusu.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/devam_gostergesi.dart';
import '../../widgets/ihale_karti.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/suzgec_alani.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/uygulama_iskeleti.dart';

/// E05
class IhalelerScreen extends ConsumerStatefulWidget {
  const IhalelerScreen({this.durum = IhaleDurumu.acik, super.key});

  /// Açılıştaki durum süzgeci, hepsi için `null`.
  final IhaleDurumu? durum;

  @override
  ConsumerState<IhalelerScreen> createState() => _IhalelerScreenState();
}

class _IhalelerScreenState extends ConsumerState<IhalelerScreen> {
  final _arama = TextEditingController();
  Timer? _bekleyenArama;
  late IhaleSuzgeci _suzgec = (
    kelime: '',
    durum: widget.durum,
    kategoriId: null,
    sehirId: null,
  );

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
            ..invalidate(urunTurleriProvider)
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
            bosMu: (sayfalar) => sayfalar.kayitlar.isEmpty,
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
              for (final ihale in sayfalar?.kayitlar ?? const <Ihale>[])
                IhaleKarti(ihale),
            ],
          ),
        ],
        alt: [
          if (sayfalar != null && sayfalar.devamiVar)
            DevamGostergesi(
              key: ValueKey((_suzgec, sayfalar.kayitlar.length)),
              hata: sayfalar.devamHatasi,
              yukle: () => ref.read(saglayici.notifier).devaminiYukle(),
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
