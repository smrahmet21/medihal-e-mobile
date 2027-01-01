import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/sehir.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  const ankara = Sehir(id: 6, ad: 'Ankara');

  late Sahte sahte;
  setUp(() {
    sahte = Sahte()
      ..auth.kullaniciId = 'kurum1'
      ..hesap(Rol.kurum);
  });

  Future<void> ac(WidgetTester tester, String adres) async {
    await sahte.ac(tester);
    await tester.git(adres);
  }

  void ucFirma() => sahte.firma
    ..koy(
      'Işık Medikal',
      tanitim: 'Ameliyathane ürünleri.',
      urunler: {
        'Steril eldiven': cerrahi,
        'Maske': cerrahi,
        'Santrifüj': laboratuvar,
      },
    )
    ..koy('İnci Sağlık', sehir: ankara, urunler: {'Tüp': laboratuvar})
    ..koy('Yeni Firma', sehir: ankara);

  Finder kart(String ad) => find.widgetWithText(Card, ad);

  Future<void> ara(WidgetTester tester, String metin) async {
    await tester.enterText(find.widgetWithText(TextField, 'Firma ara'), metin);
    await tester.pumpAndSettle();
  }

  Future<void> suz(WidgetTester tester, String etiket, String secenek) async {
    await tester.bas(
      find.widgetWithText(DropdownButtonFormField<int?>, etiket),
    );
    await tester.tap(find.text(secenek).last);
    await tester.pumpAndSettle();
  }

  group('E08 Firmalar', () {
    testWidgets('kartta ad, şehir, ürün sayısı ve kategoriler yazar', (
      tester,
    ) async {
      ucFirma();
      await ac(tester, '/firmalar');
      for (final metin in [
        'Işık Medikal',
        'İstanbul, 3 ürün',
        'Cerrahi Malzeme',
        'Laboratuvar',
      ]) {
        expect(
          find.descendant(of: kart('Işık Medikal'), matching: find.text(metin)),
          findsOneWidget,
          reason: metin,
        );
      }
      expect(find.text('Ankara, 0 ürün'), findsOneWidget);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      ucFirma();
      sahte.firma.hata = const BaglantiHatasi();
      await ac(tester, '/firmalar');
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.firma.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(kart('Işık Medikal'), findsOneWidget);
    });

    testWidgets('K1 hiç firma yoksa nedeni yazar', (tester) async {
      await ac(tester, '/firmalar');
      expect(find.text('Henüz kayıtlı firma yok.'), findsOneWidget);
    });

    testWidgets('arama Türkçe büyük harfle de bulur', (tester) async {
      ucFirma();
      await ac(tester, '/firmalar');
      await ara(tester, 'IŞIK');
      expect(kart('Işık Medikal'), findsOneWidget);
      expect(kart('İnci Sağlık'), findsNothing);

      await ara(tester, 'inci');
      expect(kart('İnci Sağlık'), findsOneWidget);
      expect(kart('Işık Medikal'), findsNothing);

      await tester.bas(find.byTooltip('Aramayı temizle'));
      expect(kart('Işık Medikal'), findsOneWidget);
    });

    testWidgets('firmadan geri dönünce arama durur, klavye açılmaz', (
      tester,
    ) async {
      ucFirma();
      await ac(tester, '/firmalar');
      await ara(tester, 'ışık');
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.bas(kart('Işık Medikal'));
      await tester.geri();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(kart('İnci Sağlık'), findsNothing);
    });

    testWidgets('kategori ve şehir süzgeci birlikte uygulanır', (tester) async {
      ucFirma();
      await ac(tester, '/firmalar');
      await suz(tester, 'Kategori', 'Laboratuvar');
      expect(kart('Işık Medikal'), findsOneWidget);
      expect(kart('İnci Sağlık'), findsOneWidget);
      expect(kart('Yeni Firma'), findsNothing);

      await suz(tester, 'Şehir', 'Ankara');
      expect(kart('Işık Medikal'), findsNothing);
      expect(kart('İnci Sağlık'), findsOneWidget);

      await suz(tester, 'Kategori', 'Hepsi');
      expect(kart('Yeni Firma'), findsOneWidget);
    });

    testWidgets('sonuç yoksa süzgeçler tek dokunuşla temizlenir', (
      tester,
    ) async {
      ucFirma();
      await ac(tester, '/firmalar');
      await suz(tester, 'Şehir', 'Ankara');
      await suz(tester, 'Kategori', 'Cerrahi Malzeme');
      expect(find.text('Bu süzgeçlere uyan firma yok.'), findsOneWidget);

      await tester.bas(find.text('Süzgeçleri temizle'));
      expect(kart('Işık Medikal'), findsOneWidget);
      expect(kart('Yeni Firma'), findsOneWidget);
      expect(find.text('Hepsi'), findsNWidgets(2));
    });

    testWidgets('seçili şehir yenilenen listede yoksa süzgeç kalkar', (
      tester,
    ) async {
      ucFirma();
      await ac(tester, '/firmalar');
      await suz(tester, 'Şehir', 'Ankara');
      sahte.firma
        ..bosalt()
        ..koy('Işık Medikal');
      await tester.asagiCek();
      expect(tester.takeException(), isNull);
      expect(kart('Işık Medikal'), findsOneWidget);
    });
  });

  group('E09 Firma Detayı', () {
    testWidgets('firmanın tanıtımı ve ürünleri görünür', (tester) async {
      ucFirma();
      await ac(tester, '/firmalar');
      await tester.bas(kart('Işık Medikal'));
      for (final metin in [
        'Işık Medikal',
        'İstanbul',
        'Ameliyathane ürünleri.',
        'Steril eldiven',
        '2 ürün',
        'Santrifüj',
      ]) {
        expect(find.text(metin), findsWidgets, reason: metin);
      }
    });

    testWidgets('K1 ürünü olmayan firmada nedeni yazar', (tester) async {
      ucFirma();
      await ac(tester, '/firmalar/firma-3');
      expect(find.text('Bu firma henüz ürün eklemedi.'), findsOneWidget);
    });

    testWidgets('K1 olmayan firma ve bağlantı hatası görünür', (tester) async {
      await ac(tester, '/firmalar/yok');
      expect(find.text('Bu firma bulunamadı.'), findsOneWidget);
      await tester.geri();

      ucFirma();
      sahte.firma.hata = const BaglantiHatasi();
      await tester.git('/firmalar/firma-1');
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.firma.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.text('Işık Medikal'), findsOneWidget);
    });

    testWidgets('aşağı çekince yeniden okunur', (tester) async {
      sahte.firma.koy('Işık Medikal');
      await ac(tester, '/firmalar/firma-1');
      sahte.firma
        ..bosalt()
        ..koy('Işık Medikal', urunler: {'Maske': cerrahi});
      await tester.asagiCek();
      expect(find.text('Maske'), findsOneWidget);
    });
  });

  void uzunFirmalar() => sahte.firma
    ..koy(
      'Çok Uzun Adlı Medikal Ürünler Sanayi ve Ticaret Anonim Şirketi ' * 2,
      tanitim: 'Uzun tanıtım yazısı. ' * 30,
      sehir: const Sehir(id: 3, ad: 'Afyonkarahisar'),
      urunler: {
        for (final ad in ['Uzun ürün adı ' * 8, 'Maske', 'Eldiven'])
          ad: cerrahi,
        'Santrifüj': laboratuvar,
      },
    )
    ..koy('Işık Medikal')
    ..koy('İnci Sağlık', urunler: {'Tüp': laboratuvar});

  ekranKurallari('E08 Firmalar', (tester) async {
    uzunFirmalar();
    await ac(tester, '/firmalar');
  });

  ekranKurallari('E08 Firmalar, sonuç yok', (tester) async {
    uzunFirmalar();
    await ac(tester, '/firmalar');
    await ara(tester, 'olmayan firma');
  });

  ekranKurallari('E09 Firma Detayı', (tester) async {
    uzunFirmalar();
    await ac(tester, '/firmalar/firma-1');
  });
}
