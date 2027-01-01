import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/bildirim.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/widgets/uygulama_iskeleti.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() {
    sahte = Sahte()
      ..auth.kullaniciId = 'firma1'
      ..hesap(Rol.firma);
  });

  Future<void> ac(WidgetTester tester) async {
    await sahte.ac(tester);
    await tester.git('/bildirimler');
  }

  final hepsi = find.ancestor(
    of: find.byIcon(Icons.done_all),
    matching: find.byType(IconButton),
  );
  final nokta = find.byWidgetPredicate(
    (parca) => parca is Icon && parca.semanticLabel == 'Okunmadı',
  );
  Finder satir(String metin) => find.widgetWithText(ListTile, metin);

  bool kalin(WidgetTester tester, String metin) =>
      tester.widget<Text>(find.text(metin)).style?.fontWeight ==
      FontWeight.w700;

  /// Zilin üstünde yazan sayı, yoksa `null`.
  String? zil(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byType(BildirimZili),
          matching: find.byType(Text),
        ),
      )
      .firstOrNull
      ?.data;

  group('E10 Bildirimler', () {
    testWidgets('yeniden eskiye sıralanır, okunmamış kalın ve noktalıdır', (
      tester,
    ) async {
      sahte.bildirim
        ..koy('Eski bildirim', okundu: true)
        ..koy('Yeni bildirim');
      tester.ekranBoyutu(const Size(400, 800));
      await ac(tester);
      expect(
        tester.getTopLeft(satir('Yeni bildirim')).dy,
        lessThan(tester.getTopLeft(satir('Eski bildirim')).dy),
      );
      expect(kalin(tester, 'Yeni bildirim'), isTrue);
      expect(kalin(tester, 'Eski bildirim'), isFalse);
      expect(nokta, findsOneWidget);
      expect(find.text('4 Ocak 2027 14:30'), findsNWidgets(2));
    });

    testWidgets('her türün kendi simgesi vardır', (tester) async {
      for (final tur in BildirimTuru.values) {
        sahte.bildirim.koy(tur.name, tur: tur);
      }
      tester.ekranBoyutu(const Size(400, 1200));
      await ac(tester);
      final simgeler = {
        for (final tur in BildirimTuru.values)
          (tester.widget<ListTile>(satir(tur.name)).leading! as Icon).icon,
      };
      expect(simgeler, hasLength(BildirimTuru.values.length));
    });

    testWidgets('dokununca okundu olur ve ihalesi açılır', (tester) async {
      final ihale = sahte.ihale.koy('Eldiven Alımı').ihale;
      sahte.bildirim
        ..koy('Başka bildirim', ihaleId: null)
        ..koy('Yeni ihale', ihaleId: ihale.id);
      await ac(tester);
      await tester.bas(satir('Yeni ihale'));
      expect(find.widgetWithText(AppBar, 'İhale Detayı'), findsOneWidget);
      expect(find.text('Eldiven Alımı'), findsOneWidget);

      await tester.geri();
      expect(kalin(tester, 'Yeni ihale'), isFalse);
      expect(kalin(tester, 'Başka bildirim'), isTrue);
      await tester.geri();
      expect(zil(tester), '1');
    });

    testWidgets('ihalesi olmayan hesap bildirimi yalnızca okundu olur', (
      tester,
    ) async {
      sahte.bildirim.koy(
        'Hesabınız onaylandı.',
        tur: BildirimTuru.hesap,
        ihaleId: null,
      );
      await ac(tester);
      await tester.bas(satir('Hesabınız onaylandı.'));
      expect(find.widgetWithText(AppBar, 'Bildirimler'), findsOneWidget);
      expect(kalin(tester, 'Hesabınız onaylandı.'), isFalse);
      expect(sahte.bildirim.kayitlar.single.okundu, isTrue);
    });

    testWidgets('okundu kaydedilemezse bildirim okunmamış kalır', (
      tester,
    ) async {
      sahte.bildirim
        ..koy('Hesabınız onaylandı.', ihaleId: null)
        ..yazmaHatasi = const BaglantiHatasi();
      await ac(tester);
      await tester.bas(satir('Hesabınız onaylandı.'));
      expect(kalin(tester, 'Hesabınız onaylandı.'), isTrue);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('yana kaydırınca silinir', (tester) async {
      sahte.bildirim
        ..koy('Kalacak')
        ..koy('Silinecek');
      await ac(tester);
      await tester.fling(satir('Silinecek'), const Offset(-400, 0), 1500);
      await tester.pumpAndSettle();
      expect(satir('Silinecek'), findsNothing);
      expect(satir('Kalacak'), findsOneWidget);
      expect([for (final k in sahte.bildirim.kayitlar) k.metin], ['Kalacak']);
    });

    testWidgets('silinemezse nedeni yazar, bildirim geri gelir', (
      tester,
    ) async {
      sahte.bildirim
        ..koy('Silinecek')
        ..yazmaHatasi = const BaglantiHatasi();
      await ac(tester);
      await tester.fling(satir('Silinecek'), const Offset(-400, 0), 1500);
      await tester.pumpAndSettle();
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(satir('Silinecek'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ekran okuyucu kullanan kişi kaydırmadan silebilir', (
      tester,
    ) async {
      final anlam = tester.ensureSemantics();
      sahte.bildirim.koy('Silinecek');
      await ac(tester);
      const eylem = CustomSemanticsAction(label: 'Bildirimi sil');
      tester.semantics.customAction(
        find.semantics.byAction(SemanticsAction.customAction),
        eylem,
      );
      await tester.pumpAndSettle();
      expect(sahte.bildirim.kayitlar, isEmpty);
      anlam.dispose();
    });

    testWidgets('hepsini okundu yap noktaları ve zili temizler', (
      tester,
    ) async {
      for (var i = 0; i < 3; i++) {
        sahte.bildirim.koy('Bildirim $i');
      }
      await ac(tester);
      await tester.bas(hepsi);
      expect(nokta, findsNothing);
      expect(tester.widget<IconButton>(hepsi).onPressed, isNull);
      await tester.geri();
      expect(zil(tester), isNull);
    });

    testWidgets('hepsi okunamazsa nedeni yazar, noktalar kalır', (
      tester,
    ) async {
      sahte.bildirim
        ..koy('Bildirim')
        ..yazmaHatasi = const BaglantiHatasi();
      await ac(tester);
      await tester.bas(hepsi);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(nokta, findsOneWidget);
      expect(tester.widget<IconButton>(hepsi).onPressed, isNotNull);
    });

    testWidgets('sayfadan çıkılsa da okundu işareti zile yansır', (
      tester,
    ) async {
      sahte.bildirim
        ..koy('Bildirim')
        ..bekleyenYazma = Completer<void>();
      await ac(tester);
      await tester.bas(hepsi);
      await tester.geri();
      expect(zil(tester), '1');

      sahte.bildirim.bekleyenYazma!.complete();
      await tester.pumpAndSettle();
      expect(zil(tester), isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('K1 bildirim yoksa söylenir, düğme kapalıdır', (tester) async {
      await ac(tester);
      expect(find.text('Henüz bildiriminiz yok.'), findsOneWidget);
      expect(tester.widget<IconButton>(hepsi).onPressed, isNull);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.bildirim
        ..koy('Bildirim')
        ..hata = const BaglantiHatasi();
      await ac(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.bildirim.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(satir('Bildirim'), findsOneWidget);
    });

    testWidgets('30 kayıttan sonrası kaydırınca gelir, hatası listeyi silmez', (
      tester,
    ) async {
      for (var i = 1; i <= 35; i++) {
        sahte.bildirim.koy('Bildirim $i');
      }
      sahte.bildirim.devamHatasi = const BaglantiHatasi();
      await ac(tester);
      expect(satir('Bildirim 35'), findsOneWidget);
      await tester.sonaKaydir();
      expect(satir('Bildirim 6'), findsOneWidget);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);

      sahte.bildirim.devamHatasi = null;
      await tester.bas(find.text('Yeniden dene'));
      await tester.sonaKaydir();
      expect(satir('Bildirim 1'), findsOneWidget);
    });
  });

  group('zil', () {
    for (final (sayi, beklenen) in [
      (0, null),
      (1, '1'),
      (9, '9'),
      (10, '9+'),
    ]) {
      testWidgets('$sayi okunmamış: ${beklenen ?? 'sayı yok'}', (tester) async {
        sahte.bildirim.koy('Okunmuş', okundu: true);
        for (var i = 0; i < sayi; i++) {
          sahte.bildirim.koy('Bildirim $i');
        }
        await sahte.ac(tester);
        expect(zil(tester), beklenen);
        expect(
          find.byTooltip(
            sayi == 0 ? 'Bildirimler' : 'Bildirimler, $sayi okunmamış',
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('sayı okunamazsa zil yine Bildirimler ekranını açar', (
      tester,
    ) async {
      sahte.bildirim.hata = const BaglantiHatasi();
      await sahte.ac(tester);
      expect(zil(tester), isNull);
      await tester.bas(find.byType(BildirimZili));
      expect(find.widgetWithText(AppBar, 'Bildirimler'), findsOneWidget);
    });
  });

  group('canlı bildirim', () {
    testWidgets('gelince zil artar, metni görünür, ana sayfa yenilenir', (
      tester,
    ) async {
      await sahte.ac(tester);
      expect(sahte.bildirim.dinleyenler, ['firma1']);
      final once = sahte.rapor.ozetOkunma;

      sahte.bildirim.gelir('Cerrahi Malzeme alanında yeni ihale: Eldiven');
      await tester.pumpAndSettle();
      expect(zil(tester), '1');
      expect(
        find.widgetWithText(
          SnackBar,
          'Cerrahi Malzeme alanında yeni ihale: Eldiven',
        ),
        findsOneWidget,
      );
      expect(sahte.rapor.ozetOkunma, once + 1);
    });

    testWidgets('liste açıkken listeye eklenir, ayrıca mesaj çıkmaz', (
      tester,
    ) async {
      sahte.bildirim.koy('Eski bildirim');
      await ac(tester);
      sahte.bildirim.gelir('Yeni bildirim');
      await tester.pumpAndSettle();
      expect(satir('Yeni bildirim'), findsOneWidget);
      expect(satir('Eski bildirim'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('yanıt gelince açık olan sorular ekranı yenilenir', (
      tester,
    ) async {
      final ihale = sahte.ihale.koy('Eldiven Alımı');
      sahte.soru.koy('Teslimat tek seferde mi?', benim: true);
      await sahte.ac(tester);
      await tester.git('/ihaleler/${ihale.ihale.id}/sorular');
      expect(find.text('Yanıt bekleniyor'), findsOneWidget);

      await sahte.soru.yanitla('soru-1', 'Evet, tek seferde.');
      sahte.bildirim.gelir(
        'Eldiven Alımı: sorunuz yanıtlandı.',
        tur: BildirimTuru.soru,
      );
      await tester.pumpAndSettle();
      expect(find.text('Evet, tek seferde.'), findsOneWidget);
      expect(find.text('Yanıt bekleniyor'), findsNothing);
    });

    testWidgets('teklif yazılırken gelen yanıt yazılanları silmez', (
      tester,
    ) async {
      final ihale = sahte.ihale.koy('Eldiven Alımı');
      sahte.urun.koy('Steril eldiven');
      await sahte.ac(tester);
      await tester.git('/ihaleler/${ihale.ihale.id}/teklif');
      await tester.yaz('Teslim süresi', '12');
      // Yenileme başarısız olsa bile form ekrandan kalkmaz.
      sahte.ihale.hata = const BaglantiHatasi();
      sahte.bildirim.gelir(
        'Eldiven Alımı: sorunuz yanıtlandı.',
        tur: BildirimTuru.soru,
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, '12'), findsOneWidget);
    });

    testWidgets('iptal edilince açık olan ihale ekranı yenilenir', (
      tester,
    ) async {
      final ihale = sahte.ihale.koy('Eldiven Alımı');
      await sahte.ac(tester);
      await tester.git('/ihaleler/${ihale.ihale.id}');
      await sahte.ihale.iptalEt(ihale.ihale.id, neden: 'İhtiyaç kalmadı.');
      sahte.bildirim.gelir(
        'Eldiven Alımı ihalesi iptal edildi.',
        tur: BildirimTuru.iptal,
      );
      await tester.pumpAndSettle();
      expect(find.text('İptal'), findsOneWidget);
      expect(find.text('Teklif ver'), findsNothing);
    });

    testWidgets('bağlantı yeniden kurulunca arada kaçanlar okunur', (
      tester,
    ) async {
      await sahte.ac(tester);
      sahte.bildirim.koy('Kopukken gelen');
      expect(zil(tester), isNull);
      sahte.bildirim.yenidenBaglan();
      await tester.pumpAndSettle();
      expect(zil(tester), '1');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('arka plandan dönünce liste yeniden okunur', (tester) async {
      await ac(tester);
      sahte.bildirim.koy('Arka planda gelen');
      await tester.onPlanaGel();
      expect(satir('Arka planda gelen'), findsOneWidget);
    });

    testWidgets('çıkışta kanal kapanır, yeni hesap kendi kanalını açar', (
      tester,
    ) async {
      await sahte.ac(tester);
      await tester.git('/ayarlar');
      await sahte.cikisYap(tester);
      expect(sahte.bildirim.dinleyenler, isEmpty);

      sahte.hesap(Rol.kurum);
      await tester.yaz('E-posta', 'kurum1@ornek.test');
      await tester.yaz('Şifre', 'deneme şifresi');
      await tester.bas(anaDugme);
      expect(sahte.bildirim.dinleyenler, ['kurum1@ornek.test']);
    });

    testWidgets('giriş yapılmadan kanal açılmaz', (tester) async {
      sahte.auth.kullaniciId = null;
      await sahte.ac(tester);
      expect(sahte.bildirim.dinleyenler, isEmpty);
    });
  });

  ekranKurallari('E10 Bildirimler', (tester) async {
    for (final tur in BildirimTuru.values) {
      sahte.bildirim
        ..koy(
          'Görüntüleme ve Ölçüm Cihazları alanında yeni ihale: Ameliyathane '
          'İçin Steril Cerrahi Eldiven Alımı (${tur.name})',
          tur: tur,
        )
        ..koy('Okunmuş bildirim', tur: tur, okundu: true);
    }
    await ac(tester);
  });
}
