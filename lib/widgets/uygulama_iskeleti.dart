import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/yetkiler.dart';
import '../models/rol.dart';
import '../providers/bildirim_provider.dart';
import '../providers/oturum_provider.dart';

final class Sekme {
  const Sekme(this.ad, this.adres, this.simge, this.seciliSimge);

  final String ad;
  final String adres;
  final IconData simge;
  final IconData seciliSimge;
}

const _anaSayfa = Sekme(
  'Ana Sayfa',
  '/ana-sayfa',
  Icons.home_outlined,
  Icons.home,
);
const _ihaleler = Sekme(
  'İhaleler',
  '/ihaleler',
  Icons.gavel_outlined,
  Icons.gavel,
);
const _profil = Sekme('Profil', '/profil', Icons.person_outline, Icons.person);

/// Her rolün dört sekmesi (docs/05 "Gezinme").
const sekmeler = <Rol, List<Sekme>>{
  Rol.kurum: [
    _anaSayfa,
    _ihaleler,
    Sekme(
      'İhalelerim',
      '/ihalelerim',
      Icons.assignment_outlined,
      Icons.assignment,
    ),
    _profil,
  ],
  Rol.firma: [
    _anaSayfa,
    _ihaleler,
    Sekme(
      'Tekliflerim',
      '/tekliflerim',
      Icons.request_quote_outlined,
      Icons.request_quote,
    ),
    _profil,
  ],
  Rol.yonetici: [
    _anaSayfa,
    _ihaleler,
    Sekme(
      'Kullanıcılar',
      '/yonetim/kullanicilar',
      Icons.group_outlined,
      Icons.group,
    ),
    _profil,
  ],
  Rol.denetci: [
    _anaSayfa,
    _ihaleler,
    Sekme('Raporlar', '/raporlar', Icons.bar_chart_outlined, Icons.bar_chart),
    _profil,
  ],
};

/// Sekme ekranlarının altındaki çubuk. Her sekme kendi gezinme geçmişini korur.
class UygulamaIskeleti extends ConsumerWidget {
  const UygulamaIskeleti({required this.rol, required this.icerik, super.key});

  final Rol rol;
  final StatefulNavigationShell icerik;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yetkiler = ref.watch(yetkilerProvider);
    // Yönetici bir yetkiyi kapattıysa sekmesi de görünmez (G22).
    final acikSekmeler = [
      for (final (sira, sekme) in sekmeler[rol]!.indexed)
        if (adresAcikMi(sekme.adres, yetkiler)) (sira, sekme),
    ];
    final secili = acikSekmeler.indexWhere((s) => s.$1 == icerik.currentIndex);
    return Scaffold(
      body: icerik,
      bottomNavigationBar: NavigationBar(
        selectedIndex: secili < 0 ? 0 : secili,
        onDestinationSelected: (i) => icerik.goBranch(acikSekmeler[i].$1),
        destinations: [
          for (final (_, sekme) in acikSekmeler)
            NavigationDestination(
              key: ValueKey(sekme.adres),
              label: sekme.ad,
              icon: Icon(sekme.simge),
              selectedIcon: Icon(sekme.seciliSimge),
            ),
        ],
      ),
    );
  }
}

/// Sekme ekranlarının üst çubuğunda durur. Sayı okunamazsa zil yine çalışır.
class BildirimZili extends ConsumerWidget {
  const BildirimZili({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final okunmamis = ref.watch(okunmamisBildirimProvider).value ?? 0;
    return IconButton(
      key: const ValueKey('zil'),
      tooltip: okunmamis == 0
          ? 'Bildirimler'
          : 'Bildirimler, $okunmamis okunmamış',
      onPressed: () => context.push('/bildirimler'),
      icon: Badge.count(
        count: okunmamis,
        maxCount: 9,
        isLabelVisible: okunmamis > 0,
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
