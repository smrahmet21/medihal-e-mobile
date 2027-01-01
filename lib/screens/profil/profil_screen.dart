import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/yetkiler.dart';
import '../../providers/oturum_provider.dart';
import '../../providers/profil_provider.dart';
import '../../models/profil.dart';
import '../../widgets/bilgi_satiri.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/uygulama_iskeleti.dart';

/// E11
class ProfilScreen extends ConsumerWidget {
  const ProfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: const [BildirimZili()],
      ),
      body: UcDurum(
        durum: ref.watch(profilimProvider),
        yenile: () => ref.invalidate(profilimProvider),
        icerik: (ayrinti) => KartListesi(
          yenile: () => ref.refresh(profilimProvider.future),
          ust: [
            _Bilgiler(ayrinti),
            _Menu(firmaId: ayrinti.firma?.id),
          ],
          gruplar: const [],
        ),
      ),
    );
  }
}

class _Bilgiler extends StatelessWidget {
  const _Bilgiler(this.ayrinti);

  final ProfilAyrintisi ayrinti;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final (:profil, :kurum, :firma) = ayrinti;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(profil.adSoyad, style: tema.textTheme.titleLarge),
            Text(
              profil.rol.ad,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 24),
            if (kurum != null) ...[
              BilgiSatiri(etiket: 'Kurum adı', deger: kurum.ad),
              BilgiSatiri(etiket: 'Şehir', deger: kurum.sehirAdi),
            ],
            if (firma != null) ...[
              BilgiSatiri(etiket: 'Firma adı', deger: firma.ad),
              BilgiSatiri(etiket: 'Şehir', deger: firma.sehirAdi),
            ],
            BilgiSatiri(etiket: 'E-posta', deger: profil.eposta),
            BilgiSatiri(
              etiket: 'Telefon',
              deger: profil.telefon ?? 'Eklenmedi',
            ),
            if (profil.vergiNo case final vergiNo?)
              BilgiSatiri(etiket: 'Vergi numarası', deger: vergiNo),
          ],
        ),
      ),
    );
  }
}

/// Rolün yetkisi olmayan ekranlar listelenmez. Alt çubukta sekmesi olanlar da tekrarlanmaz.
class _Menu extends ConsumerWidget {
  const _Menu({required this.firmaId});

  final String? firmaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rol = ref.watch(rolumProvider);
    final yetkiler = ref.watch(yetkilerProvider);
    final sekmeAdresleri = {
      for (final sekme in sekmeler[rol] ?? const <Sekme>[]) sekme.adres,
    };
    final ogeler = [
      ('Profili düzenle', '/profil/duzenle', Icons.edit_outlined),
      if (firmaId != null)
        ('Firma sayfamı gör', '/firmalar/$firmaId', Icons.storefront_outlined),
      ('Ürünlerim', '/urunlerim', Icons.inventory_2_outlined),
      ('Takip ettiklerim', '/takip', Icons.bookmark_border),
      ('Firmalar', '/firmalar', Icons.business_outlined),
      ('Roller ve yetkiler', '/yonetim/roller', Icons.key_outlined),
      ('Kategoriler', '/yonetim/kategoriler', Icons.category_outlined),
      ('Raporlar', '/raporlar', Icons.bar_chart_outlined),
      ('İşlem kayıtları', '/denetim/kayitlar', Icons.history),
      ('Ayarlar', '/ayarlar', Icons.settings_outlined),
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (ad, adres, simge) in ogeler)
            if (adresAcikMi(adres, yetkiler) && !sekmeAdresleri.contains(adres))
              ListTile(
                key: ValueKey(adres),
                leading: Icon(simge),
                title: Text(ad),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(adres),
              ),
        ],
      ),
    );
  }
}
