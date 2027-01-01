import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/yetkiler.dart';
import '../../models/ihale.dart';
import '../../models/ihale_durumu.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/oturum_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/ihale_karti.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/uygulama_iskeleti.dart';

const _sekmeler = <IhaleDurumu, String>{
  IhaleDurumu.acik: 'Açık ihaleniz yok.',
  IhaleDurumu.yakinda: 'Yayınlanmayı bekleyen ihaleniz yok.',
  IhaleDurumu.kapali: 'Kapanmış ihaleniz yok.',
  IhaleDurumu.iptal: 'İptal ettiğiniz ihale yok.',
};

/// E15
class IhalelerimScreen extends ConsumerWidget {
  const IhalelerimScreen({this.sekme = IhaleDurumu.acik, super.key});

  /// İlk açılan sekme.
  final IhaleDurumu sekme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: _sekmeler.length,
      initialIndex: _sekmeler.keys.toList().indexOf(sekme),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('İhalelerim'),
          actions: const [BildirimZili()],
          bottom: TabBar(
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            tabs: [for (final durum in _sekmeler.keys) Tab(text: durum.ad)],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/ihalelerim/yeni'),
          icon: const Icon(Icons.add),
          label: const Text('İhale aç'),
        ),
        body: UcDurum(
          durum: ref.watch(ihalelerimProvider),
          yenile: () => ref.invalidate(ihalelerimProvider),
          bosMu: (kayitlar) => kayitlar.isEmpty,
          bosDurum: const BosDurum(mesaj: 'Henüz ihale açmadınız.'),
          icerik: (kayitlar) => TabBarView(
            children: [
              for (final MapEntry(key: durum, value: bosMesaji)
                  in _sekmeler.entries)
                _Liste([
                  for (final kayit in kayitlar)
                    if (kayit.ihale.durum == durum) kayit,
                ], bosMesaji: bosMesaji),
            ],
          ),
        ),
      ),
    );
  }
}

class _Liste extends ConsumerWidget {
  const _Liste(this.kayitlar, {required this.bosMesaji});

  final List<SonucluIhale> kayitlar;
  final String bosMesaji;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bu yetki yoksa sonucun seçilip seçilmediği okunamaz.
    final sonucGorebilir = ref
        .watch(yetkilerProvider)
        .contains(Yetki.teklifIncele);
    bool bekliyor(SonucluIhale kayit) => sonucGorebilir && kayit.sonucBekliyor;

    return KartListesi(
      altBosluk: KartListesi.dugmePayi,
      yenile: () => ref.refresh(ihalelerimProvider.future),
      ust: [if (kayitlar.isEmpty) BosDurum(mesaj: bosMesaji)],
      gruplar: [
        (
          baslik: null,
          kartlar: [
            for (final kayit in kayitlar.where(bekliyor))
              IhaleKarti(kayit.ihale, uyari: 'Sonuç bekliyor'),
            for (final kayit in kayitlar)
              if (!bekliyor(kayit)) IhaleKarti(kayit.ihale),
          ],
        ),
      ],
    );
  }
}
