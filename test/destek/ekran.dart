import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/tema.dart';

/// Widget testlerinin ortak adımları. Testte yalnızca denenen davranış yazsın diye
/// dokunma, doldurma ve ekran ayarı buradadır.
extension EkranAdimlari on WidgetTester {
  /// Öğeye gerekirse kaydırır, dokunur ve ekranın durulmasını bekler.
  Future<void> bas(Finder oge) async {
    await ensureVisible(oge);
    await pumpAndSettle();
    await tap(oge);
    await pumpAndSettle();
  }

  Future<void> yaz(String etiket, String metin) async {
    await ensureVisible(alan(etiket));
    await enterText(alan(etiket), metin);
    await pump();
  }

  /// Adresi, ekrandaki düğmeye dokunulmuş gibi açık sayfanın üstünde açar.
  Future<void> git(String adres) async {
    yonlendirici.push<void>(adres).ignore();
    await pumpAndSettle();
  }

  GoRouter get yonlendirici => GoRouter.of(element(find.byType(Scaffold).last));

  /// Listeyi aşağı çeker.
  Future<void> asagiCek() async {
    await fling(find.byType(ListView), const Offset(0, 400), 1000);
    await pumpAndSettle();
  }

  /// Ekrandaki listeleri en alta kaydırır. Uzun listenin sonu kaydırdıkça belli olur.
  Future<void> sonaKaydir() async {
    final listeler = [
      for (final liste in stateList<ScrollableState>(find.byType(Scrollable)))
        if (liste.position.axis == Axis.vertical) liste.position,
    ];
    for (final liste in listeler) {
      while (liste.pixels < liste.maxScrollExtent) {
        liste.jumpTo(liste.maxScrollExtent);
        await pumpAndSettle();
      }
    }
  }

  /// Telefonun geri tuşu.
  Future<void> geri() async {
    await binding.handlePopRoute();
    await pumpAndSettle();
  }

  /// Kullanıcı başka uygulamaya geçip geri dönmüş gibi.
  Future<void> onPlanaGel() async {
    for (final durum in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(durum);
    }
    await pumpAndSettle();
  }

  void ekranBoyutu(Size boyut, {double yaziOlcegi = 1}) {
    view
      ..devicePixelRatio = 1
      ..physicalSize = boyut;
    platformDispatcher.textScaleFactorTestValue = yaziOlcegi;
    addTearDown(view.reset);
    addTearDown(platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// En dar hedef telefon ve büyütülmüş yazı (K4).
  void darEkran() => ekranBoyutu(const Size(360, 640), yaziOlcegi: 1.3);
}

/// Etiketi verilen form alanı.
Finder alan(String etiket) => find.widgetWithText(TextFormField, etiket);

/// Ekrandaki tek ana düğme.
final anaDugme = find.byType(FilledButton);

/// Tek bir parçayı uygulamanın teması ve diliyle gösterir.
Widget temali(Widget parca) => MaterialApp(
  theme: uygulamaTemasi(),
  locale: const Locale('tr', 'TR'),
  supportedLocales: const [Locale('tr', 'TR')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: parca,
);

/// Her ekranın uyması gereken kurallar. Yeni ekran bu testleri tek satırla alır.
///
/// [ac], ekranı denenecek duruma getirir. Kaydırılan ekranın altta kalan kısmı da denensin diye
/// yerleşim kontrolü uzun bir ekranda tekrarlanır.
void ekranKurallari(String ad, Future<void> Function(WidgetTester) ac) {
  group('$ad ekran kuralları', () {
    const boyutlar = {
      'K4 360 dp genişlik ve 1,3 yazı boyutunda taşmaz': (Size(360, 640), 1.3),
      'K4 800 dp genişlikte taşmaz': (Size(800, 1280), 1.0),
    };
    boyutlar.forEach((kural, ayar) {
      testWidgets(kural, (tester) async {
        final (boyut, olcek) = ayar;
        tester.ekranBoyutu(boyut, yaziOlcegi: olcek);
        await ac(tester);
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets(
      'K4 en alttaki yazı telefonun gezinme çubuğunun altında kalmaz',
      (tester) async {
        const cubuk = FakeViewPadding(bottom: 48);
        tester.ekranBoyutu(const Size(360, 640));
        tester.view
          ..padding = cubuk
          ..viewPadding = cubuk;
        await ac(tester);
        await tester.sonaKaydir();
        for (final yazi in find.byType(Text).evaluate()) {
          final yer = tester.getRect(find.byElementPredicate((e) => e == yazi));
          if (yer.top >= 640) continue;
          expect(
            yer.bottom,
            lessThanOrEqualTo(640 - cubuk.bottom),
            reason: '${yazi.widget}',
          );
        }
      },
    );

    testWidgets('dokunma alanı, düğme adı ve yazı karşıtlığı yeterlidir', (
      tester,
    ) async {
      final anlam = tester.ensureSemantics();
      tester.ekranBoyutu(const Size(360, 1600));
      await ac(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      anlam.dispose();
    });
  });
}
