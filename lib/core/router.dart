import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/hesap_durumu.dart';
import '../models/ihale_durumu.dart';
import '../models/oturum.dart';
import '../models/rol.dart';
import '../models/teklif_sonucu.dart';
import '../providers/oturum_provider.dart';
import '../screens/ana_sayfa/ana_sayfa_screen.dart';
import '../screens/bildirim/bildirimler_screen.dart';
import '../screens/denetim/kayitlar_screen.dart';
import '../screens/denetim/raporlar_screen.dart';
import '../screens/firma/firma_detay_screen.dart';
import '../screens/firma/firmalar_screen.dart';
import '../screens/firma/urun_formu_screen.dart';
import '../screens/firma/urunlerim_screen.dart';
import '../screens/giris/giris_screen.dart';
import '../screens/giris/hesap_durumu_screen.dart';
import '../screens/giris/kayit_screen.dart';
import '../screens/ihale/ihale_detay_screen.dart';
import '../screens/ihale/ihale_formu_screen.dart';
import '../screens/ihale/ihaleler_screen.dart';
import '../screens/ihale/ihalelerim_screen.dart';
import '../screens/ihale/sorular_screen.dart';
import '../screens/ihale/takip_ettiklerim_screen.dart';
import '../screens/profil/ayarlar_screen.dart';
import '../screens/profil/profil_duzenle_screen.dart';
import '../screens/profil/profil_screen.dart';
import '../screens/profil/sifre_degistir_screen.dart';
import '../screens/teklif/gelen_teklifler_screen.dart';
import '../screens/teklif/kazanan_screen.dart';
import '../screens/teklif/teklif_detay_screen.dart';
import '../screens/teklif/teklif_formu_screen.dart';
import '../screens/teklif/tekliflerim_screen.dart';
import '../screens/yonetim/kategoriler_screen.dart';
import '../screens/yonetim/kullanici_detay_screen.dart';
import '../screens/yonetim/kullanicilar_screen.dart';
import '../screens/yonetim/roller_screen.dart';
import '../widgets/uygulama_iskeleti.dart';
import 'yetkiler.dart';

const _giris = '/giris';
const _kayit = '/kayit';
const _hesapDurumu = '/hesap-durumu';
const _anaSayfa = '/ana-sayfa';

/// 30 ekranın adresleri (docs/05 "Ekran listesi").
/// `/urunlerim/yeni`, `/urunlerim/:id` kalıbına da uyduğu için ondan önce yazılır.
final ekranlar = <String, GoRouterWidgetBuilder>{
  _giris: (_, _) => const GirisScreen(), // E01
  _kayit: (_, _) => const KayitScreen(), // E02
  _hesapDurumu: (_, _) => const HesapDurumuScreen(), // E03
  _anaSayfa: (_, _) => const AnaSayfaScreen(), // E04
  '/ihaleler': (_, durum) => IhalelerScreen(
    key: _acilis(durum),
    durum: durum.uri.queryParameters['durum'] == 'hepsi'
        ? null
        : durum.sec('durum', IhaleDurumu.values) ?? IhaleDurumu.acik,
  ), // E05
  '/ihaleler/:id': (_, durum) =>
      IhaleDetayScreen(ihaleId: durum.pathParameters['id']!), // E06
  '/ihaleler/:id/sorular': (_, durum) =>
      SorularScreen(ihaleId: durum.pathParameters['id']!), // E07
  '/firmalar': (_, _) => const FirmalarScreen(), // E08
  '/firmalar/:id': (_, durum) =>
      FirmaDetayScreen(firmaId: durum.pathParameters['id']!), // E09
  '/bildirimler': (_, _) => const BildirimlerScreen(), // E10
  '/profil': (_, _) => const ProfilScreen(), // E11
  '/profil/duzenle': (_, _) => const ProfilDuzenleScreen(), // E12
  '/ayarlar': (_, _) => const AyarlarScreen(), // E13
  '/ayarlar/sifre': (_, _) => const SifreDegistirScreen(), // E14
  '/ihalelerim': (_, durum) => IhalelerimScreen(
    key: _acilis(durum),
    sekme: durum.sec('sekme', IhaleDurumu.values) ?? IhaleDurumu.acik,
  ), // E15
  '/ihalelerim/yeni': (_, _) => const IhaleFormuScreen(), // E16
  '/ihalelerim/:id/duzenle': (_, durum) =>
      IhaleFormuScreen(ihaleId: durum.pathParameters['id']), // E16
  '/ihaleler/:id/teklifler': (_, durum) =>
      GelenTekliflerScreen(ihaleId: durum.pathParameters['id']!), // E17
  '/ihaleler/:id/kazanan': (_, durum) =>
      KazananScreen(ihaleId: durum.pathParameters['id']!), // E18
  '/urunlerim': (_, _) => const UrunlerimScreen(), // E19
  '/urunlerim/yeni': (_, _) => const UrunFormuScreen(), // E20
  '/urunlerim/:id': (_, durum) =>
      UrunFormuScreen(urunId: durum.pathParameters['id']), // E20
  '/ihaleler/:id/teklif': (_, durum) =>
      TeklifFormuScreen(ihaleId: durum.pathParameters['id']!), // E21
  '/tekliflerim': (_, durum) => TekliflerimScreen(
    key: _acilis(durum),
    sekme: durum.sec('sekme', TeklifSonucu.values) ?? TeklifSonucu.bekliyor,
  ), // E22
  '/teklifler/:id': (_, durum) =>
      TeklifDetayScreen(teklifId: durum.pathParameters['id']!), // E23
  '/takip': (_, _) => const TakipEttiklerimScreen(), // E24
  '/yonetim/kullanicilar': (_, durum) => KullanicilarScreen(
    key: _acilis(durum),
    sekme: durum.sec('durum', HesapDurumu.values) ?? HesapDurumu.beklemede,
    rol: durum.sec('rol', Rol.values),
  ), // E25
  '/yonetim/kullanicilar/:id': (_, durum) =>
      KullaniciDetayScreen(kullaniciId: durum.pathParameters['id']!), // E26
  '/yonetim/roller': (_, _) => const RollerScreen(), // E27
  '/yonetim/kategoriler': (_, _) => const KategorilerScreen(), // E28
  '/denetim/kayitlar': (_, _) => const KayitlarScreen(), // E29
  '/raporlar': (_, _) => const RaporlarScreen(), // E30
};

/// Ana sayfadaki karttan gelince ekran, kartın istediği süzgeçle baştan açılır. Alt çubuktan
/// gelince anahtar değişmez, ekran bırakıldığı gibi kalır.
Key _acilis(GoRouterState durum) => ValueKey((durum.uri.query, durum.extra));

extension on GoRouterState {
  /// Adresin sonundaki `?sekme=kapali` gibi değer. Yoksa veya tanınmıyorsa `null`.
  T? sec<T extends Enum>(String ad, List<T> degerler) =>
      degerler.asNameMap()[uri.queryParameters[ad]];
}

/// Açılmak istenen adres bu oturuma uygunsa `null`, değilse gidilecek adres.
String? yonlendir(Oturum oturum, String yol) => switch (oturum) {
  OturumYok() => yol == _giris || yol == _kayit ? null : _giris,
  OturumBekliyor() => yol == _hesapDurumu ? null : _hesapDurumu, // G20
  OturumAcik(:final yetkiler) => adresAcikMi(yol, yetkiler) ? null : _anaSayfa,
};

final routerProvider = Provider<GoRouter>((ref) {
  // Rol değişince yönlendirici baştan kurulur. Sekmeler role göredir ve çıkış yapan kullanıcının
  // açık sayfaları sonrakine kalmamalıdır.
  final rol = ref.watch(rolumProvider);
  final oturum = ValueNotifier(ref.read(oturumProvider).value);
  ref.listen(oturumProvider, (_, yeni) => oturum.value = yeni.value);

  final router = GoRouter(
    initialLocation: _anaSayfa,
    refreshListenable: oturum,
    redirect: (_, durum) => switch (oturum.value) {
      null => null,
      final acik => yonlendir(acik, durum.uri.path),
    },
    routes: _rotalar(rol),
  );
  ref.onDispose(() {
    router.dispose();
    oturum.dispose();
  });
  return router;
});

/// Rolün sekmeleri alt çubuğun içinde, diğer ekranlar onun üstünde tam ekran açılır.
List<RouteBase> _rotalar(Rol? rol) {
  GoRoute rota(String adres) => GoRoute(path: adres, builder: ekranlar[adres]);

  final sekmeAdresleri = [
    if (rol != null)
      for (final sekme in sekmeler[rol]!) sekme.adres,
  ];
  return [
    if (rol != null)
      StatefulShellRoute.indexedStack(
        builder: (_, _, icerik) => UygulamaIskeleti(rol: rol, icerik: icerik),
        branches: [
          for (final adres in sekmeAdresleri)
            StatefulShellBranch(routes: [rota(adres)]),
        ],
      ),
    for (final adres in ekranlar.keys)
      if (!sekmeAdresleri.contains(adres)) rota(adres),
  ];
}
