import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../models/ihale_durumu.dart';
import '../../models/teklif.dart';
import '../../models/teklif_sonucu.dart';
import '../../providers/teklif_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/teklif_karti.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/uygulama_iskeleti.dart';

const _sekmeler = <TeklifSonucu, ({String ad, String bosMesaji})>{
  TeklifSonucu.bekliyor: (
    ad: 'Bekleyen',
    bosMesaji: 'Sonucunu bekleyen teklifiniz yok.',
  ),
  TeklifSonucu.kazandi: (
    ad: 'Kazanan',
    bosMesaji: 'Kazanan teklifiniz henüz yok.',
  ),
  TeklifSonucu.kaybetti: (
    ad: 'Kazanamayan',
    bosMesaji: 'Kazanamayan teklifiniz yok.',
  ),
};

/// E22
class TekliflerimScreen extends ConsumerWidget {
  const TekliflerimScreen({this.sekme = TeklifSonucu.bekliyor, super.key});

  /// İlk açılan sekme.
  final TeklifSonucu sekme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: _sekmeler.length,
      initialIndex: _sekmeler.keys.toList().indexOf(sekme),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tekliflerim'),
          actions: const [BildirimZili()],
          bottom: TabBar(
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            tabs: [for (final sekme in _sekmeler.values) Tab(text: sekme.ad)],
          ),
        ),
        body: UcDurum(
          durum: ref.watch(tekliflerimProvider),
          yenile: () => ref.invalidate(tekliflerimProvider),
          bosMu: (teklifler) => teklifler.isEmpty,
          bosDurum: BosDurum(
            mesaj: 'Henüz teklif vermediniz.',
            dugme: OutlinedButton(
              onPressed: () => context.go('/ihaleler'),
              child: const Text('İhalelere git'),
            ),
          ),
          icerik: (teklifler) => TabBarView(
            children: [
              for (final MapEntry(key: sonuc, value: sekme)
                  in _sekmeler.entries)
                _Liste([
                  for (final teklif in teklifler)
                    if (teklif.sonuc == sonuc) teklif,
                ], bosMesaji: sekme.bosMesaji),
            ],
          ),
        ),
      ),
    );
  }
}

class _Liste extends ConsumerWidget {
  const _Liste(this.teklifler, {required this.bosMesaji});

  final List<Teklif> teklifler;
  final String bosMesaji;

  @override
  Widget build(BuildContext context, WidgetRef ref) => KartListesi(
    yenile: () => ref.refresh(tekliflerimProvider.future),
    ust: [if (teklifler.isEmpty) BosDurum(mesaj: bosMesaji)],
    gruplar: [
      (
        baslik: null,
        kartlar: [
          for (final teklif in teklifler)
            TeklifKarti(
              teklif: teklif,
              baslik: teklif.ihaleBasligi,
              bilgiler: [
                teklif.kurumAdi,
                'Son tarih: ${tarihYaz(teklif.sonTarih)}',
              ],
              etiketler: [
                SonucEtiketi(
                  teklif.sonuc,
                  ihaleIptal: teklif.ihaleDurumu == IhaleDurumu.iptal,
                ),
              ],
            ),
        ],
      ),
    ],
  );
}
