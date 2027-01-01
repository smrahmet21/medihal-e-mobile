import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/hatalar.dart';
import '../../core/ortam.dart';
import '../../models/bildirim_tercihi.dart';
import '../../models/rol.dart';
import '../../providers/oturum_provider.dart';
import '../../providers/profil_provider.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/uc_durum.dart';

/// Her rolün alabildiği ve kapatabildiği bildirimler (docs/modules/notification.md "Ne zaman, kime?").
const _rolTercihleri = <Rol, Map<TercihTuru, (String, String)>>{
  Rol.firma: {
    TercihTuru.yeniIhale: (
      'Yeni ihaleler',
      'Ürün eklediğiniz bir alanda ihale açılınca',
    ),
    TercihTuru.sonuc: (
      'İhale sonuçları',
      'Teklif verdiğiniz ihale sonuçlanınca',
    ),
    TercihTuru.soru: ('Sorular', 'Sorduğunuz soru yanıtlanınca'),
  },
  Rol.kurum: {TercihTuru.soru: ('Sorular', 'İhalenize yeni soru gelince')},
};

/// E13
class AyarlarScreen extends ConsumerWidget {
  const AyarlarScreen({super.key});

  Future<void> _cikisYap(BuildContext context, WidgetRef ref) async {
    final onay = await const OnayPenceresi(
      baslik: 'Çıkış yapılsın mı?',
      mesaj: 'Yeniden girmek için e-posta ve şifreniz gerekir.',
      onayMetni: 'Çıkış yap',
    ).sor(context);
    // Girişe yönlendirici götürür.
    if (onay && context.mounted) {
      await ref.read(oturumProvider.notifier).cikisYap();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tercihler = _rolTercihleri[ref.watch(rolumProvider)];
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding:
            const EdgeInsets.all(16) +
            EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        children: [
          const _Baslik('Bildirimler'),
          Card(
            clipBehavior: Clip.antiAlias,
            child: tercihler == null
                ? const ListTile(
                    leading: Icon(Icons.notifications_outlined),
                    title: Text('Hesap bildirimleri'),
                    subtitle: Text('Her zaman gelir, kapatılamaz.'),
                  )
                : _Tercihler(tercihler),
          ),
          const SizedBox(height: 16),
          const _Baslik('Hesap'),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Şifre değiştir'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/ayarlar/sifre'),
                ),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Uygulama sürümü'),
                  subtitle: Text(Ortam.surum),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            key: const ValueKey('cikis'),
            onPressed: () => _cikisYap(context, ref),
            child: const Text('Çıkış yap'),
          ),
        ],
      ),
    );
  }
}

class _Baslik extends StatelessWidget {
  const _Baslik(this.metin);

  final String metin;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(metin, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class _Tercihler extends ConsumerWidget {
  const _Tercihler(this.turler);

  final Map<TercihTuru, (String, String)> turler;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: UcDurum(
        durum: ref.watch(bildirimTercihiProvider),
        yenile: () => ref.invalidate(bildirimTercihiProvider),
        icerik: (tercih) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final MapEntry(key: tur, value: (ad, aciklama))
                in turler.entries)
              _TercihDugmesi(
                tur: tur,
                ad: ad,
                aciklama: aciklama,
                acik: tercih.acikMi(tur),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text('İptal ve hesap bildirimleri kapatılamaz.'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TercihDugmesi extends ConsumerStatefulWidget {
  const _TercihDugmesi({
    required this.tur,
    required this.ad,
    required this.aciklama,
    required this.acik,
  });

  final TercihTuru tur;
  final String ad;
  final String aciklama;
  final bool acik;

  @override
  ConsumerState<_TercihDugmesi> createState() => _TercihDugmesiState();
}

class _TercihDugmesiState extends ConsumerState<_TercihDugmesi> {
  var _kaydediliyor = false;

  Future<void> _degistir(bool acik) async {
    setState(() => _kaydediliyor = true);
    try {
      await ref
          .read(bildirimTercihiProvider.notifier)
          .degistir(widget.tur, acik: acik);
    } on UygulamaHatasi catch (hata) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tercih kaydedilemedi. ${hata.mesaj}')),
      );
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
    value: widget.acik,
    onChanged: _kaydediliyor ? null : _degistir,
    title: Text(widget.ad),
    subtitle: Text(widget.aciklama),
  );
}
