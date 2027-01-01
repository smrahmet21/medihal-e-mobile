import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/widgets/uygulama_iskeleti.dart';

import '../destek/dokuman.dart';
import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() => sahte = Sahte());

  Future<void> ac(WidgetTester tester, Rol rol, {Set<String>? yetkiler}) async {
    sahte
      ..auth.kullaniciId = 'kisi'
      ..hesap(rol, yetkiler: yetkiler);
    await sahte.ac(tester);
  }

  List<String> sekmeAdlari(WidgetTester tester) => tester
      .widgetList<NavigationDestination>(find.byType(NavigationDestination))
      .map((sekme) => sekme.label)
      .toList();

  Finder baslik(String ad) => find.widgetWithText(AppBar, ad);
  Finder sekme(String ad) => find.widgetWithText(NavigationDestination, ad);

  GoRouter yonlendirici(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).last));

  testWidgets('uygulama Türkçe açılır', (tester) async {
    await sahte.ac(tester);
    final baglam = tester.element(find.text('MEDİHAL-E'));
    expect(Localizations.localeOf(baglam), const Locale('tr', 'TR'));
    expect(MaterialLocalizations.of(baglam).cancelButtonLabel, 'İptal');
  });

  group('sekmeler', () {
    const beklenen = {
      Rol.kurum: 'İhalelerim',
      Rol.firma: 'Tekliflerim',
      Rol.yonetici: 'Kullanıcılar',
      Rol.denetci: 'Raporlar',
    };
    beklenen.forEach((rol, ucuncu) {
      testWidgets('${rol.ad}: üçüncü sekme $ucuncu', (tester) async {
        await ac(tester, rol);
        expect(sekmeAdlari(tester), [
          'Ana Sayfa',
          'İhaleler',
          ucuncu,
          'Profil',
        ]);
        for (final ad in [ucuncu, 'Profil', 'İhaleler', 'Ana Sayfa']) {
          await tester.bas(sekme(ad));
          expect(baslik(ad), findsOneWidget);
          expect(find.byType(BildirimZili), findsOneWidget);
        }
      });
    });

    testWidgets('G22 yetkisi kapatılan sekme görünmez', (tester) async {
      await ac(tester, Rol.firma, yetkiler: {Yetki.ihaleOku});
      expect(sekmeAdlari(tester), ['Ana Sayfa', 'İhaleler', 'Profil']);
      await tester.bas(sekme('Profil'));
      expect(baslik('Profil'), findsOneWidget);
    });

    testWidgets('açık olan sekmenin yetkisi kapatılınca ana sayfaya dönülür', (
      tester,
    ) async {
      await ac(tester, Rol.firma);
      await tester.bas(sekme('Tekliflerim'));
      sahte.hesap(Rol.firma, yetkiler: {Yetki.ihaleOku});
      await tester.onPlanaGel();
      expect(baslik('Ana Sayfa'), findsOneWidget);
      expect(sekmeAdlari(tester), isNot(contains('Tekliflerim')));
    });
  });

  testWidgets('zil Bildirimler ekranını açar, geri dönülür', (tester) async {
    await ac(tester, Rol.kurum);
    await tester.bas(find.byTooltip('Bildirimler'));
    expect(baslik('Bildirimler'), findsOneWidget);
    await tester.geri();
    expect(baslik('Ana Sayfa'), findsOneWidget);
  });

  testWidgets('sekme olmayan rolde aynı ekran tam sayfa açılır', (
    tester,
  ) async {
    await ac(tester, Rol.yonetici);
    yonlendirici(tester).push<void>('/raporlar').ignore();
    await tester.pumpAndSettle();
    expect(baslik('Raporlar'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  for (final ekran in ekranListesi()) {
    if (ekran.roller.isEmpty) continue;
    testWidgets('${ekran.no} ${ekran.adres} izinli rolde açılır', (
      tester,
    ) async {
      await ac(tester, ekran.roller.first);
      final adres = ekran.adres.replaceAll(':id', '4f1c');
      yonlendirici(tester).push<void>(adres).ignore();
      await tester.pumpAndSettle();
      expect(yonlendirici(tester).state.uri.path, adres);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('yetkisiz ve tanımsız adres ana sayfaya döner', (tester) async {
    await ac(tester, Rol.firma);
    for (final adres in ['/yonetim/roller', '/yok', '/giris']) {
      await tester.bas(sekme('Profil'));
      yonlendirici(tester).go(adres);
      await tester.pumpAndSettle();
      expect(baslik('Ana Sayfa'), findsOneWidget, reason: adres);
    }
  });

  group('oturum', () {
    testWidgets('açılışta internet yoksa çıkış yapılmış sayılmaz', (
      tester,
    ) async {
      sahte.profil.hata = const BaglantiHatasi();
      await ac(tester, Rol.kurum);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(find.text('E-posta'), findsNothing);

      sahte.profil.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(baslik('Ana Sayfa'), findsOneWidget);
    });

    testWidgets('açılışta hata sürerse çıkış yapılabilir', (tester) async {
      sahte.profil.hata = const BeklenmeyenHata();
      await ac(tester, Rol.kurum);
      await tester.bas(find.text('Çıkış yap'));
      expect(find.text('E-posta'), findsOneWidget);
    });

    testWidgets('ön plana gelince profil yeniden okunur', (tester) async {
      await ac(tester, Rol.kurum);
      final once = sahte.profil.okunma;
      await tester.onPlanaGel();
      expect(sahte.profil.okunma, once + 1);

      sahte.hesap(Rol.kurum, durum: HesapDurumu.askida);
      await tester.onPlanaGel();
      expect(find.text('Hesabınız askıya alındı.'), findsOneWidget);
    });

    testWidgets('ön plana gelince internet yoksa açık ekran kalır', (
      tester,
    ) async {
      await ac(tester, Rol.kurum);
      await tester.bas(sekme('İhalelerim'));
      sahte.profil.hata = const BaglantiHatasi();
      await tester.onPlanaGel();
      expect(baslik('İhalelerim'), findsOneWidget);
      expect(sekmeAdlari(tester), hasLength(4));
    });

    testWidgets('oturumu sunucu kapatırsa giriş ekranı açılır', (tester) async {
      await ac(tester, Rol.kurum);
      sahte.auth.disaridanKapat();
      await tester.pumpAndSettle();
      expect(find.text('E-posta'), findsOneWidget);
    });

    testWidgets('çıkıştan sonra başka rol kendi sekmeleriyle açılır', (
      tester,
    ) async {
      await ac(tester, Rol.kurum);
      await tester.bas(sekme('İhalelerim'));
      await tester.bas(find.text('Çıkış yap'));
      expect(find.byType(NavigationBar), findsNothing);

      sahte.hesap(Rol.denetci);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'E-posta'),
        'denetci@ornek.test',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Şifre'),
        'deneme şifresi',
      );
      await tester.bas(find.byType(FilledButton));
      expect(baslik('Ana Sayfa'), findsOneWidget);
      expect(sekmeAdlari(tester), contains('Raporlar'));
    });
  });

  for (final rol in Rol.values) {
    ekranKurallari('${rol.ad} iskeleti', (tester) => ac(tester, rol));
  }
}
