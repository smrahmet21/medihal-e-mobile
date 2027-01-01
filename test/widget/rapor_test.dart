import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/rapor.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/widgets/cubuk_grafik.dart';
import 'package:medihale_mobil/widgets/sayi_karti.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

RaporOzeti _ozet({
  int toplam = 9,
  int kapanan = 6,
  int sonuclanan = 4,
  double? ortalama = 2.5,
}) => RaporOzeti(
  toplamIhale: toplam,
  durumaGore: {
    IhaleDurumu.yakinda: 0,
    IhaleDurumu.acik: 2,
    IhaleDurumu.kapali: kapanan,
    IhaleDurumu.iptal: 1,
  },
  kategoriyeGore: const [
    (ad: 'Görüntüleme ve Ölçüm Cihazları', renk: '#0F6B70', sayi: 8),
    (ad: 'Laboratuvar', renk: '#6A3F9C', sayi: 2),
  ],
  ayaGore: [
    for (var ay = 1; ay <= 13; ay++)
      (ay: DateTime(2026, ay), sayi: ay == 3 ? 0 : ay),
  ],
  kapananIhale: kapanan,
  sonuclananIhale: sonuclanan,
  ortalamaTeklifSayisi: ortalama,
);

void main() {
  late Sahte sahte;
  setUp(() {
    sahte = Sahte()
      ..auth.kullaniciId = 'denetci'
      ..hesap(Rol.denetci);
  });

  Future<void> ac(WidgetTester tester) async {
    await sahte.ac(tester);
    await tester.bas(find.widgetWithText(NavigationDestination, 'Raporlar'));
  }

  ({String deger, String? altBilgi}) kart(WidgetTester tester, String baslik) {
    final kart = tester.widget<SayiKarti>(
      find.widgetWithText(SayiKarti, baslik),
    );
    return (deger: kart.deger, altBilgi: kart.altBilgi);
  }

  bool secili(WidgetTester tester, String donem) => tester
      .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, donem))
      .selected;

  group('E30 Raporlar', () {
    testWidgets('son 12 ay seçili gelir, sayılar yazar', (tester) async {
      sahte.rapor.raporlar = {RaporDonemi.son12Ay: _ozet()};
      await ac(tester);
      expect(secili(tester, 'Son 12 ay'), isTrue);
      expect(kart(tester, 'Toplam ihale'), (
        deger: '9',
        altBilgi: '2 açık, 6 kapalı, 1 iptal',
      ));
      expect(kart(tester, 'Sonuçlanan ihale'), (
        deger: '%67',
        altBilgi: 'Kapanan 6 ihale içinde 4',
      ));
      expect(kart(tester, 'Ortalama teklif').deger, '2,5');
    });

    testWidgets('kapanan ihale yoksa oran ve ortalama 0 değil çizgidir', (
      tester,
    ) async {
      sahte.rapor.raporlar = {
        RaporDonemi.son12Ay: _ozet(kapanan: 0, sonuclanan: 0, ortalama: null),
      };
      await ac(tester);
      expect(kart(tester, 'Sonuçlanan ihale').deger, '-');
      expect(kart(tester, 'Ortalama teklif').deger, '-');
    });

    testWidgets('kategori ve ay çubuklarında değer yazar', (tester) async {
      sahte.rapor.raporlar = {RaporDonemi.son12Ay: _ozet()};
      tester.ekranBoyutu(const Size(400, 2000));
      await ac(tester);
      final [kategoriler, aylar] = tester
          .widgetList<CubukGrafik>(find.byType(CubukGrafik))
          .toList();
      expect(
        [for (final cubuk in kategoriler.cubuklar) (cubuk.ad, cubuk.deger)],
        [('Görüntüleme ve Ölçüm Cihazları', 8), ('Laboratuvar', 2)],
      );
      expect(aylar.cubuklar, hasLength(13));
      expect(
        (aylar.cubuklar.first.ad, aylar.cubuklar.last.ad),
        ('Oca 2026', 'Oca 2027'),
      );
    });

    testWidgets('dönem değişince yeni rapor gelene kadar eskisi durur', (
      tester,
    ) async {
      sahte.rapor.raporlar = {
        RaporDonemi.son12Ay: _ozet(),
        RaporDonemi.son30Gun: _ozet(toplam: 3),
      };
      await ac(tester);
      final bekleyen = sahte.rapor.bekleyen = Completer<void>();
      await tester.tap(find.text('Son 30 gün'));
      await tester.pump();
      await tester.pump();
      expect(secili(tester, 'Son 30 gün'), isTrue);
      expect(secili(tester, 'Son 12 ay'), isFalse);
      expect(kart(tester, 'Toplam ihale').deger, '9');
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      bekleyen.complete();
      await tester.pumpAndSettle();
      expect(kart(tester, 'Toplam ihale').deger, '3');
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('K1 dönemde ihale yoksa söylenir, dönem değiştirilebilir', (
      tester,
    ) async {
      sahte.rapor.raporlar = {
        RaporDonemi.son12Ay: _ozet(toplam: 0),
        RaporDonemi.son6Ay: _ozet(),
      };
      await ac(tester);
      expect(find.text('Bu dönemde ihale yok.'), findsOneWidget);
      expect(find.byType(SayiKarti), findsNothing);

      await tester.bas(find.text('Son 30 gün'));
      expect(
        find.text('Bu dönemde ihale yok.'),
        findsOneWidget,
        reason: 'hiç ihale yokken rapor boş döner',
      );
      await tester.bas(find.text('Son 6 ay'));
      expect(find.byType(SayiKarti), findsNWidgets(3));
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.rapor
        ..raporlar = {RaporDonemi.son12Ay: _ozet()}
        ..hata = const BaglantiHatasi();
      await ac(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.rapor.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.byType(SayiKarti), findsNWidgets(3));
    });
  });

  group('CubukGrafik', () {
    Future<void> ciz(WidgetTester tester, List<Cubuk> cubuklar) =>
        tester.pumpWidget(temali(Scaffold(body: CubukGrafik(cubuklar))));

    testWidgets('çubuk boyu değerle orantılıdır, 0 değerinde çubuk yoktur', (
      tester,
    ) async {
      await ciz(tester, const [
        (ad: 'Dört', deger: 4, renk: null),
        (ad: 'Bir', deger: 1, renk: Color(0xFF6A3F9C)),
        (ad: 'Sıfır', deger: 0, renk: null),
      ]);
      expect(
        [
          for (final cubuk in tester.widgetList<FractionallySizedBox>(
            find.byType(FractionallySizedBox),
          ))
            cubuk.widthFactor,
        ],
        [1, 0.25],
      );
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('bütün değerler 0 olunca da çizilir', (tester) async {
      await ciz(tester, const [
        (ad: 'Oca 2027', deger: 0, renk: null),
        (ad: 'Şub 2027', deger: 0, renk: null),
      ]);
      expect(tester.takeException(), isNull);
      expect(find.text('0'), findsNWidgets(2));
    });

    testWidgets('ekran okuyucu adı ve değeri birlikte okur', (tester) async {
      final anlam = tester.ensureSemantics();
      await ciz(tester, const [(ad: 'Laboratuvar', deger: 1200, renk: null)]);
      expect(find.bySemanticsLabel('Laboratuvar\n1.200'), findsOneWidget);
      anlam.dispose();
    });
  });

  ekranKurallari('E30 Raporlar', (tester) async {
    sahte.rapor.raporlar = {RaporDonemi.son12Ay: _ozet(toplam: 12345)};
    await ac(tester);
  });
}
