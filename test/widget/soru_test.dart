import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/rol.dart';

import '../destek/dokuman.dart';
import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() => sahte = Sahte());

  const adres = '/ihaleler/ihale-1/sorular';
  const soruMetni = 'Teslimat tek seferde mi yapılacak?';

  Future<void> ac(WidgetTester tester, Rol rol, {Set<String>? yetkiler}) async {
    sahte
      ..auth.kullaniciId = 'kisi'
      ..hesap(rol, yetkiler: yetkiler);
    if (sahte.ihale.kayitlar.isEmpty) sahte.ihale.koy('Eldiven Alımı');
    await sahte.ac(tester);
    await tester.git(adres);
  }

  final sor = find.widgetWithText(FilledButton, 'Soru sor');
  final yanitla = find.widgetWithText(OutlinedButton, 'Yanıtla');
  Finder kart(String soru) => find.widgetWithText(Card, soru);
  Finder kartta(String soru, String metin) =>
      find.descendant(of: kart(soru), matching: find.text(metin));

  group('E07 İhale Soruları', () {
    testWidgets('yeniden eskiye sıralanır, yanıtı ve zamanları yazar', (
      tester,
    ) async {
      sahte.soru
        ..koy('Birinci sorunun metni', yanit: 'Evet, tek seferde.')
        ..koy('İkinci sorunun metni');
      tester.ekranBoyutu(const Size(400, 1200));
      await ac(tester, Rol.denetci);
      expect(
        tester.getTopLeft(kart('İkinci sorunun metni')).dy,
        lessThan(tester.getTopLeft(kart('Birinci sorunun metni')).dy),
      );
      for (final metin in [
        '4 Ocak 2027 10:00',
        'Evet, tek seferde.',
        '5 Ocak 2027 11:00',
      ]) {
        expect(kartta('Birinci sorunun metni', metin), findsOneWidget);
      }
      expect(kartta('Birinci sorunun metni', 'Yanıt bekleniyor'), findsNothing);
      expect(
        kartta('İkinci sorunun metni', 'Yanıt bekleniyor'),
        findsOneWidget,
      );
    });

    testWidgets('G24 firma yalnızca kendi sorusunu tanır', (tester) async {
      sahte.soru
        ..koy('Başka firmanın sorusu')
        ..koy('Benim sorduğum soru', benim: true);
      await ac(tester, Rol.firma);
      expect(kartta('Benim sorduğum soru', 'Sizin sorunuz'), findsOneWidget);
      expect(find.text('Sizin sorunuz'), findsOneWidget);
    });

    testWidgets('K1 soru yoksa söylenir', (tester) async {
      await ac(tester, Rol.denetci);
      expect(find.text('Henüz soru sorulmadı.'), findsOneWidget);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.soru
        ..koy(soruMetni)
        ..hata = const BaglantiHatasi();
      await ac(tester, Rol.denetci);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.soru.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(kart(soruMetni), findsOneWidget);
    });

    testWidgets('İhale Detayı ekranından açılır', (tester) async {
      sahte.ihale.koy('Eldiven Alımı').soruSayisi = 2;
      sahte
        ..auth.kullaniciId = 'kisi'
        ..hesap(Rol.denetci);
      tester.ekranBoyutu(const Size(400, 1600));
      await sahte.ac(tester);
      await tester.git('/ihaleler/ihale-1');
      await tester.bas(find.text('Sorular (2)'));
      expect(find.widgetWithText(AppBar, 'İhale Soruları'), findsOneWidget);
    });
  });

  group('G24 kim, ne zaman?', () {
    for (final durum in IhaleDurumu.values) {
      final acik = durum == IhaleDurumu.acik;
      testWidgets('${durum.ad} ihalede firma ${acik ? 'sorar' : 'soramaz'}, '
          'kurum ${acik ? 'yanıtlar' : 'yanıtlayamaz'}', (tester) async {
        sahte.ihale.koy('Eldiven Alımı', durum: durum);
        sahte.soru.koy(soruMetni);
        await ac(tester, Rol.firma);
        expect(sor, acik ? findsOneWidget : findsNothing);
        expect(yanitla, findsNothing);

        await tester.pumpWidget(const SizedBox());
        await ac(tester, Rol.kurum);
        expect(sor, findsNothing);
        expect(yanitla, acik ? findsOneWidget : findsNothing);
      });
    }

    testWidgets('başka kurum yanıtlayamaz', (tester) async {
      sahte.ihale.koy('Eldiven Alımı', kurumId: 'kurum-2');
      sahte.soru.koy(soruMetni);
      await ac(tester, Rol.kurum);
      expect(kart(soruMetni), findsOneWidget);
      expect(yanitla, findsNothing);
    });

    testWidgets('yanıtlanmış soruda düğme yoktur', (tester) async {
      sahte.soru.koy(soruMetni, yanit: 'Evet.');
      await ac(tester, Rol.kurum);
      expect(yanitla, findsNothing);
    });

    for (final (rol, yetki) in [
      (Rol.firma, Yetki.soruSor),
      (Rol.kurum, Yetki.soruYanitla),
    ]) {
      testWidgets('G22 $yetki kapalıysa ${rol.ad} düğmeyi görmez', (
        tester,
      ) async {
        sahte.soru.koy(soruMetni);
        await ac(
          tester,
          rol,
          yetkiler: {...rolYetkileri()[rol]!}..remove(yetki),
        );
        expect(kart(soruMetni), findsOneWidget);
        expect(sor, findsNothing);
        expect(yanitla, findsNothing);
      });
    }
  });

  group('soru sorma', () {
    final gonder = find.widgetWithText(FilledButton, 'Soruyu gönder');

    testWidgets('gönderilen soru listede etiketiyle görünür', (tester) async {
      await ac(tester, Rol.firma);
      await tester.bas(sor);
      expect(
        find.text(
          'Sorunuzu herkes görür, adınız görünmez. Fiyat ve firma bilgisi '
          'yazmayın.',
        ),
        findsOneWidget,
      );
      await tester.yaz('Soru', '  $soruMetni ');
      await tester.bas(gonder);
      expect(find.text('Sorunuz gönderildi.'), findsOneWidget);
      expect(kartta(soruMetni, 'Sizin sorunuz'), findsOneWidget);
      expect(sahte.soru.kayitlar.single.soru, soruMetni);
    });

    testWidgets('10 karakterden kısa soru gönderilmez', (tester) async {
      await ac(tester, Rol.firma);
      await tester.bas(sor);
      await tester.yaz('Soru', '123456789');
      await tester.bas(gonder);
      expect(sahte.soru.kayitlar, isEmpty);
      await tester.yaz('Soru', '1234567890');
      await tester.bas(gonder);
      expect(sahte.soru.kayitlar, hasLength(1));
    });

    testWidgets('ihale bu arada kapandıysa nedeni yazar, düğme kalkar', (
      tester,
    ) async {
      await ac(tester, Rol.firma);
      await tester.bas(sor);
      await tester.yaz('Soru', soruMetni);
      sahte.ihale.kayitlar.clear();
      sahte.ihale.koy('Eldiven Alımı', durum: IhaleDurumu.kapali);
      sahte.soru.yazmaHatasi = const KuralHatasi(
        'Soru yalnızca ihale açıkken sorulabilir.',
        'G24',
      );
      await tester.bas(gonder);
      expect(
        find.text('Soru yalnızca ihale açıkken sorulabilir.'),
        findsOneWidget,
      );
      expect(find.text(soruMetni), findsOneWidget, reason: 'yazılan kalır');

      await tester.geri();
      await tester.bas(find.text('Çık'));
      expect(sor, findsNothing);
    });
  });

  group('yanıtlama', () {
    final gonder = find.widgetWithText(FilledButton, 'Yanıtı gönder');

    testWidgets('onaydan sonra gönderilir, soru yanıtlanmış olur', (
      tester,
    ) async {
      sahte.soru.koy(soruMetni);
      await ac(tester, Rol.kurum);
      await tester.bas(yanitla);
      await tester.yaz('Yanıt', ' Evet, tek seferde. ');
      await tester.bas(gonder);
      expect(
        find.text('Yanıtı herkes görür ve sonradan değiştirilemez.'),
        findsOneWidget,
      );
      await tester.bas(find.text('Vazgeç'));
      expect(sahte.soru.kayitlar.single.yanit, isNull);

      await tester.bas(gonder);
      await tester.bas(find.widgetWithText(FilledButton, 'Gönder'));
      expect(find.text('Yanıtınız gönderildi.'), findsOneWidget);
      expect(kartta(soruMetni, 'Evet, tek seferde.'), findsOneWidget);
      expect(yanitla, findsNothing);
      expect(sahte.soru.kayitlar.single.yanit, 'Evet, tek seferde.');
    });

    testWidgets('boş yanıt için onay sorulmaz', (tester) async {
      sahte.soru.koy(soruMetni);
      await ac(tester, Rol.kurum);
      await tester.bas(yanitla);
      await tester.yaz('Yanıt', '   ');
      await tester.bas(gonder);
      expect(find.text('Yanıt gönderilsin mi?'), findsNothing);
    });

    testWidgets('yanıtlanınca ana sayfadaki sayı yenilenir', (tester) async {
      sahte.soru.koy(soruMetni);
      await ac(tester, Rol.kurum);
      final once = sahte.rapor.ozetOkunma;
      await tester.bas(yanitla);
      await tester.yaz('Yanıt', 'Evet.');
      await tester.bas(gonder);
      await tester.bas(find.widgetWithText(FilledButton, 'Gönder'));
      await tester.geri();
      expect(sahte.rapor.ozetOkunma, greaterThan(once));
    });
  });

  for (final rol in [Rol.firma, Rol.kurum]) {
    ekranKurallari('E07 ${rol.ad}', (tester) async {
      sahte.soru
        ..koy('Uzun bir soru metni. ' * 10, yanit: 'Uzun bir yanıt. ' * 20)
        ..koy('Uzun bir soru metni. ' * 10, benim: rol == Rol.firma);
      await ac(tester, rol);
    });
  }

  ekranKurallari('E07 soru formu, hatalı', (tester) async {
    await ac(tester, Rol.firma);
    await tester.bas(sor);
    await tester.yaz('Soru', 'kısa');
    await tester.bas(find.text('Soruyu gönder'));
  });

  ekranKurallari('E07 yanıt formu', (tester) async {
    sahte.soru.koy('Uzun bir soru metni. ' * 20);
    await ac(tester, Rol.kurum);
    await tester.bas(yanitla);
  });
}
