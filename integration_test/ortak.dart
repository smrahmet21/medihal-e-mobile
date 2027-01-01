import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/main.dart' as uygulama;
import 'package:medihale_mobil/models/ihale_detayi.dart';

import '../test/backend/ortak.dart';

export '../test/backend/ortak.dart';

/// Uçtan uca akışların ortak adımları. Uygulamanın kendisi açılır, test projesine bağlanır.
/// Hazırlık ve temizlik test/backend/ortak.dart yardımcılarıyla yapılır.
///
/// flutter test integration_test --dart-define-from-file=env/test.json

/// Her akış dosyasında main içinde çağrılır.
void akis(String ad, Future<void> Function(WidgetTester) adimlar) {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  ortamiHazirla();
  testWidgets(ad, (tester) async {
    await uygulama.main();
    await tester.oturumuKapat();
    await adimlar(tester);
  });
}

/// Öğe metniyle değil anahtarıyla bulunur, böylece yazı değişince akış bozulmaz.
Finder anahtar<T>(T deger) => find.byKey(ValueKey<T>(deger));

/// İhale Detayı ekranının yüklenmiş içeriği.
Finder detay(DenemeIhalesi ihale) => anahtar('ihale-${ihale.id}');

/// Bu sürede gelmeyen öğe gelmeyecek sayılır.
const _enCok = Duration(seconds: 30);

extension AkisAdimlari on WidgetTester {
  /// Koşul sağlanana kadar ekranı çizer. Sabit süre beklenmez.
  Future<void> _kadar(
    String beklenen,
    bool Function() kosul, {
    Future<void> Function()? arada,
  }) async {
    final bitis = DateTime.now().add(_enCok);
    while (!kosul()) {
      if (DateTime.now().isAfter(bitis)) {
        fail('$beklenen görünmedi. Ekranda: ${_metinler().join(' | ')}');
      }
      await arada?.call();
      await pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> bekle(Finder oge) =>
      _kadar('$oge', () => oge.evaluate().isNotEmpty);

  Future<void> yuklensin() => _kadar(
    'yüklenen içerik',
    () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
  );

  /// Öğe gelince ve sayfası yerine oturunca dokunur.
  Future<void> dokun(Finder oge) async {
    await bekle(oge);
    await ensureVisible(oge.last);
    final hedef = oge.hitTestable();
    await _kadar(
      '$oge',
      () => hedef.evaluate().isNotEmpty && _gecisBitti(hedef.evaluate().last),
    );
    await tap(hedef.last);
    await pump();
  }

  /// Öğeyi taşıyan sayfalardan hiçbiri açılma veya kapanma hareketinde değil mi?
  bool _gecisBitti(BuildContext oge) {
    var sayfa = ModalRoute.of(oge);
    while (sayfa != null) {
      if (!sayfa.animation!.isCompleted ||
          !sayfa.secondaryAnimation!.isDismissed) {
        return false;
      }
      sayfa = ModalRoute.of(sayfa.navigator!.context);
    }
    return true;
  }

  /// Uzun listede öğe ancak ekrana yaklaşınca çizilir.
  Future<void> listedeDokun(Finder oge) async {
    await _kadar(
      '$oge',
      () => oge.evaluate().isNotEmpty,
      arada: () async {
        final liste = find.byType(ListView).hitTestable();
        if (liste.evaluate().isEmpty) return;
        await drag(liste.first, const Offset(0, -200), warnIfMissed: false);
      },
    );
    await dokun(oge);
  }

  Future<void> doldur(String alan, String metin) async {
    final oge = anahtar(alan);
    await bekle(oge);
    await ensureVisible(oge);
    await enterText(oge, metin);
    await pump();
  }

  /// Açılır listeyi açar, [deger] kimlikli satırı seçer.
  Future<void> sec(String alan, int deger) async {
    await dokun(anahtar(alan));
    await listedeSec(anahtar(deger));
  }

  /// Açık listede satırın kendisi değil, onu saran alan dokunulabilirdir.
  Future<void> listedeSec(Finder satir) =>
      dokunKapansin(find.ancestor(of: satir, matching: find.byType(InkWell)));

  /// Pencere kapanmadan sonraki alana dokunulamaz, kapanması beklenir.
  Future<void> dokunKapansin(Finder oge) async {
    await bekle(oge.hitTestable());
    final secilen = oge.hitTestable().evaluate().last;
    await dokun(oge);
    await _kadar('kapanan pencere', () => !secilen.mounted);
  }

  // Oturum

  /// Yarıda kesilen bir çalıştırmadan kalan oturum varsa kapatır.
  Future<void> oturumuKapat() async {
    final giris = anahtar('kayitOl');
    final onaysiz = anahtar('yenile');
    final acik = find.byType(NavigationBar);
    await _kadar(
      'ilk ekran',
      () => [giris, onaysiz, acik].any((oge) => oge.evaluate().isNotEmpty),
    );
    if (acik.evaluate().isNotEmpty) await cikisYap();
    if (onaysiz.evaluate().isNotEmpty) await dokun(anahtar('cikis'));
    await bekle(giris);
  }

  Future<void> girisYap(String eposta) async {
    await doldur('eposta', eposta);
    await doldur('sifre', ornekSifre);
    await dokun(anahtar('gonder'));
  }

  /// Açık sayfalar kapatılır, Ayarlar ekranından çıkılır.
  Future<void> cikisYap() async {
    await sekmelereDon();
    await dokun(anahtar('/profil'));
    await listedeDokun(anahtar('/ayarlar'));
    await dokun(anahtar('cikis'));
    await dokun(anahtar('onay'));
    await bekle(anahtar('kayitOl'));
  }

  Future<void> hesapDegistir(String eposta) async {
    await cikisYap();
    await girisYap(eposta);
    await bekle(find.byType(NavigationBar));
  }

  /// Geri okuna basa basa alt çubuğun göründüğü ekrana döner.
  Future<void> sekmelereDon() async {
    while (find.byType(NavigationBar).hitTestable().evaluate().isEmpty) {
      await geri();
    }
  }

  Future<void> geri() async {
    final ok = find.byType(BackButton);
    await bekle(ok.hitTestable());
    final sayfa = ok.hitTestable().evaluate().last;
    await dokun(ok);
    await _kadar('önceki sayfa', () => !sayfa.mounted);
  }

  /// Sekme ise sekmesine dokunur. Değilse ekranı, düğmesi olmasa da adresiyle açar.
  Future<void> ac(String adres) async {
    Element sayfa() => element(find.byType(Scaffold).last);
    if (anahtar(adres).evaluate().isNotEmpty) {
      await dokun(anahtar(adres));
    } else {
      GoRouter.of(sayfa()).push<void>(adres).ignore();
    }
    await _kadar(
      '$adres ekranı',
      () => GoRouterState.of(sayfa()).uri.path == adres && _gecisBitti(sayfa()),
    );
  }

  // Ekrandaki yazılar

  Iterable<String> _metinler() =>
      widgetList<RichText>(find.byType(RichText))
          .map((yazi) => yazi.text.toPlainText());

  /// Sayfadaki bütün yazılar. Kaydırınca çizilenler de sayılır.
  Future<String> sayfadakiYazilar() async {
    final yazilar = {..._metinler()};
    final liste = find.byType(Scrollable).hitTestable().first;
    final konum = state<ScrollableState>(liste).position;
    while (konum.pixels < konum.maxScrollExtent) {
      konum.jumpTo((konum.pixels + 300).clamp(0, konum.maxScrollExtent));
      await pump();
      yazilar.addAll(_metinler());
    }
    return yazilar.join('\n');
  }

  // İhale

  /// İhale formunu doldurur ve gönderir. Bugün açılıp bugün biten, tek şartlı ihale olur.
  Future<DenemeIhalesi> ihaleAcEkrandan() async {
    final tur = await urunTuru('Cerrahi eldiven');
    final baslik = 'Uçtan uca ${DateTime.now().microsecondsSinceEpoch}';
    addTearDown(() async {
      final acilan = await servis
          .from('ihale')
          .select('id')
          .eq('baslik', baslik)
          .maybeSingle();
      if (acilan != null) await ihaleTemizle(acilan['id'] as String, baslik);
    });

    await listedeDokun(anahtar('/ihalelerim/yeni'));
    await sec('kategori', tur.kategoriId);
    await sec('urun-${tur.kategoriId}', tur.id);
    await doldur('miktar', '100');
    await doldur('baslik', baslik);
    await doldur('aciklama', 'Uçtan uca test için açılan ihale.');
    for (final alan in ['yayinTarihi', 'sonTarih']) {
      await dokun(anahtar(alan));
      // Takvim bugün seçili açılır, son düğmesi seçimi onaylar.
      await dokunKapansin(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextButton),
        ),
      );
    }
    await dokun(anahtar('sartEkle'));
    await enterText(
      find.descendant(
        of: anahtar('sartlar'),
        matching: find.byType(EditableText),
      ),
      'Steril olmalı.',
    );
    await dokun(anahtar('gonder'));

    // Kaydedilince formun yerine İhale Detayı açılır.
    await bekle(anahtar(IhaleDugmesi.iptalEt));
    final satir = await servis
        .from('ihale')
        .select('id')
        .eq('baslik', baslik)
        .single();
    final ihale = (id: satir['id'] as String, baslik: baslik);
    await bekle(detay(ihale));
    return ihale;
  }

  /// Zile, sonra bu ihalenin [tur] bildirimine dokunur. İhale Detayı açılır.
  Future<void> bildirimdenAc(
    Hesap hesap,
    DenemeIhalesi ihale,
    String tur,
  ) async {
    final bildirim = await servis
        .from('bildirim')
        .select('id, profil!inner(eposta)')
        .eq('profil.eposta', hesap.eposta)
        .eq('ihale_id', ihale.id)
        .eq('tur', tur)
        .single();
    await dokun(anahtar('zil'));
    await dokun(anahtar(bildirim['id'] as String));
    await bekle(detay(ihale));
  }
}
