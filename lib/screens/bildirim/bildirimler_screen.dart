import 'dart:async';

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/hatalar.dart';
import '../../models/bildirim.dart';
import '../../providers/bildirim_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/devam_gostergesi.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/uc_durum.dart';

/// E10
class BildirimlerScreen extends ConsumerWidget {
  const BildirimlerScreen({super.key});

  /// Başarısızsa nedenini gösterir ve `false` döndürür.
  Future<bool> _dene(
    BuildContext context,
    Future<void> Function() istek,
  ) async {
    final mesajlar = ScaffoldMessenger.of(context);
    try {
      await istek();
      return true;
    } on UygulamaHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final durum = ref.watch(bildirimlerProvider);
    final liste = durum.gosterilen;
    final islemler = ref.read(bildirimlerProvider.notifier);
    final okunmamisVar = (ref.watch(okunmamisBildirimProvider).value ?? 0) > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bildirimler'),
        actions: [
          IconButton(
            tooltip: 'Hepsini okundu yap',
            onPressed: okunmamisVar && liste != null
                ? () => _dene(context, islemler.hepsiniOkunduYap)
                : null,
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: KartListesi(
        yenile: () {
          ref.invalidate(okunmamisBildirimProvider);
          return ref.refresh(bildirimlerProvider.future);
        },
        ust: [
          UcDurum(
            durum: durum,
            yenile: () => ref.invalidate(bildirimlerProvider),
            bosMu: (liste) => liste.kayitlar.isEmpty && !liste.devamiVar,
            bosDurum: const BosDurum(
              mesaj: 'Henüz bildiriminiz yok.',
              simge: Icons.notifications_none,
            ),
            // Kartlar aşağıda, yalnızca ekrana girince çizilir.
            icerik: (_) => const SizedBox.shrink(),
          ),
        ],
        gruplar: [
          (
            baslik: null,
            kartlar: [
              for (final bildirim in liste?.kayitlar ?? const <Bildirim>[])
                _BildirimKarti(
                  key: ValueKey(bildirim.id),
                  bildirim,
                  ac: () {
                    unawaited(islemler.okunduYap(bildirim));
                    if (bildirim.ihaleId case final id?) {
                      context.push('/ihaleler/$id');
                    }
                  },
                  sil: () => _dene(context, () => islemler.sil(bildirim.id)),
                  kaldir: () => islemler.kaldir(bildirim.id),
                ),
            ],
          ),
        ],
        alt: [
          if (liste != null && liste.devamiVar)
            DevamGostergesi(
              // Okundu işareti listeyi değiştirir ama boyunu değiştirmez, bu yüzden anahtar listenin kendisidir.
              key: ValueKey(liste.kayitlar),
              hata: liste.devamHatasi,
              yukle: islemler.devaminiYukle,
            ),
        ],
      ),
    );
  }
}

/// Yana kaydırınca silinir, silinemezse yerine döner. Onay istenmez, çünkü bildirimin kaynağı
/// ihalede durur.
class _BildirimKarti extends StatelessWidget {
  const _BildirimKarti(
    this.bildirim, {
    required this.ac,
    required this.sil,
    required this.kaldir,
    super.key,
  });

  final Bildirim bildirim;
  final VoidCallback ac;
  final Future<bool> Function() sil;
  final VoidCallback kaldir;

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final okundu = bildirim.okundu;
    return Dismissible(
      key: ValueKey(bildirim.id),
      confirmDismiss: (_) => sil(),
      onDismissed: (_) => kaldir(),
      background: DecoratedBox(
        decoration: BoxDecoration(
          color: renkler.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete_outline, color: renkler.onErrorContainer),
      ),
      child: Card(
        clipBehavior: Clip.antiAlias,
        // Ekran okuyucu kullanan kişi yana kaydıramaz, silmeyi işlem menüsünden yapar.
        child: Semantics(
          customSemanticsActions: {
            const CustomSemanticsAction(label: 'Bildirimi sil'): () async {
              if (await sil()) kaldir();
            },
          },
          child: ListTile(
            onTap: ac,
            leading: Icon(switch (bildirim.tur) {
              BildirimTuru.yeniIhale => Icons.gavel_outlined,
              BildirimTuru.sonuc => Icons.emoji_events_outlined,
              BildirimTuru.soru => Icons.forum_outlined,
              BildirimTuru.iptal => Icons.event_busy_outlined,
              BildirimTuru.hesap => Icons.person_outline,
              BildirimTuru.diger => Icons.notifications_outlined,
            }, color: okundu ? renkler.onSurfaceVariant : renkler.primary),
            title: Text(
              bildirim.metin,
              style: TextStyle(fontWeight: okundu ? null : FontWeight.w700),
            ),
            subtitle: Text(zamanYaz(bildirim.olusturuldu)),
            trailing: okundu
                ? null
                : Icon(
                    Icons.circle,
                    size: 12,
                    color: renkler.secondary,
                    semanticLabel: 'Okunmadı',
                  ),
          ),
        ),
      ),
    );
  }
}
