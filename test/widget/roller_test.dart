import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/rol.dart';

import '../destek/dokuman.dart';
import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() {
    sahte = Sahte()
      ..auth.kullaniciId = 'yonetici'
      ..hesap(Rol.yonetici);
  });

  Future<void> ac(WidgetTester tester, [Rol? rol]) async {
    await sahte.ac(tester);
    await tester.git('/yonetim/roller');
    if (rol != null) {
      await tester.bas(find.widgetWithText(ChoiceChip, rol.ad));
    }
  }

  final adlar = {for (final yetki in yetkiTablosu()) yetki.kod: yetki.ad};
  Finder dugme(String kod) => find.widgetWithText(SwitchListTile, adlar[kod]!);
  SwitchListTile durumu(WidgetTester tester, String kod) =>
      tester.widget<SwitchListTile>(dugme(kod));

  group('E27 Roller ve Yetkiler', () {
    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.rol.hata = const BaglantiHatasi();
      await ac(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);

      sahte.rol.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(dugme(Yetki.rolYonet), findsOneWidget);
    });

    for (final rol in Rol.values) {
      testWidgets('G22 ${rol.ad} rolünde yalnızca verilebilecek yetkiler var', (
        tester,
      ) async {
        tester.ekranBoyutu(const Size(360, 2000));
        await ac(tester, rol);
        final acik = rolYetkileri()[rol]!;
        verilebilirRolTablosu().forEach((kod, roller) {
          final beklenen = roller.contains(rol);
          expect(
            dugme(kod),
            beklenen ? findsOneWidget : findsNothing,
            reason: kod,
          );
          if (beklenen) {
            expect(durumu(tester, kod).value, acik.contains(kod), reason: kod);
          }
        });
      });
    }

    testWidgets('yetkiler modül başlıkları altında toplanır', (tester) async {
      tester.ekranBoyutu(const Size(360, 2000));
      await ac(tester, Rol.kurum);
      final sira = [
        'İhale',
        adlar[Yetki.ihaleOku]!,
        adlar[Yetki.ihaleYaz]!,
        'Soru',
        adlar[Yetki.soruYanitla]!,
        'Teklif',
        adlar[Yetki.teklifIncele]!,
        adlar[Yetki.kazananSec]!,
        'Firma ve ürün',
        adlar[Yetki.firmaOku]!,
      ];
      final yerler = [
        for (final metin in sira) tester.getTopLeft(find.text(metin)).dy,
      ];
      expect(yerler, [...yerler]..sort());
      expect(find.text('Yönetim'), findsNothing);
    });

    testWidgets('G22 kilitli iki yetki kapalı düğme ve nedeniyle görünür', (
      tester,
    ) async {
      tester.ekranBoyutu(const Size(360, 2000));
      await ac(tester);
      for (final kod in [Yetki.rolYonet, Yetki.kullaniciYonet]) {
        expect(durumu(tester, kod).value, isTrue);
        expect(durumu(tester, kod).onChanged, isNull, reason: kod);
      }
      expect(durumu(tester, Yetki.kategoriYonet).onChanged, isNotNull);
      expect(find.text('Kaldırılırsa kimse geri veremez.'), findsNWidgets(2));
    });

    testWidgets('G22 kaldırmadan önce sorulur, vazgeçince değişmez', (
      tester,
    ) async {
      await ac(tester, Rol.kurum);
      await tester.bas(dugme(Yetki.ihaleYaz));
      expect(
        find.text(
          "Kurum rolünden 'İhale açma ve düzenleme' yetkisi kaldırılsın mı? "
          'Bütün kurum hesapları etkilenir.',
        ),
        findsOneWidget,
      );
      await tester.bas(find.text('Vazgeç'));
      expect(durumu(tester, Yetki.ihaleYaz).value, isTrue);
      expect(sahte.rol.istekler, isEmpty);

      await tester.bas(dugme(Yetki.ihaleYaz));
      await tester.bas(find.text('Kaldır'));
      expect(durumu(tester, Yetki.ihaleYaz).value, isFalse);
      expect(sahte.rol.istekler, [
        (rol: Rol.kurum, yetki: Yetki.ihaleYaz, acik: false),
      ]);
    });

    testWidgets('verirken sorulmaz', (tester) async {
      sahte.rol.yetkileri[Rol.kurum]!.remove(Yetki.ihaleYaz);
      await ac(tester, Rol.kurum);
      await tester.bas(dugme(Yetki.ihaleYaz));
      expect(find.byType(AlertDialog), findsNothing);
      expect(durumu(tester, Yetki.ihaleYaz).value, isTrue);
      expect(sahte.rol.istekler, [
        (rol: Rol.kurum, yetki: Yetki.ihaleYaz, acik: true),
      ]);
    });

    testWidgets('kaydedilirken düğme kapalıdır, hatada eski haline döner', (
      tester,
    ) async {
      final yazma = sahte.rol.bekleyenYazma = Completer<void>();
      await ac(tester, Rol.kurum);
      await tester.bas(dugme(Yetki.ihaleYaz));
      await tester.bas(find.text('Kaldır'));
      expect(durumu(tester, Yetki.ihaleYaz).value, isFalse);
      expect(durumu(tester, Yetki.ihaleYaz).onChanged, isNull);

      sahte.rol.yazmaHatasi = const BaglantiHatasi();
      yazma.complete();
      await tester.pumpAndSettle();
      expect(durumu(tester, Yetki.ihaleYaz).value, isTrue);
      expect(durumu(tester, Yetki.ihaleYaz).onChanged, isNotNull);
      expect(
        find.text('Yetki değiştirilemedi. ${const BaglantiHatasi().mesaj}'),
        findsOneWidget,
      );
    });

    testWidgets('G22 kendi rolünün yetkisi değişince ekranlar hemen uyar', (
      tester,
    ) async {
      await sahte.ac(tester);
      await tester.bas(find.text('Profil'));
      expect(find.text('Kategoriler'), findsOneWidget);
      await tester.bas(find.text('Roller ve yetkiler'));

      // Gerçeğinde oturum bilgisi aynı tablodan okunur.
      sahte.hesap(
        Rol.yonetici,
        yetkiler: rolYetkileri()[Rol.yonetici]!..remove(Yetki.kategoriYonet),
      );
      await tester.bas(dugme(Yetki.kategoriYonet));
      await tester.bas(find.text('Kaldır'));
      await tester.geri();
      expect(find.text('Roller ve yetkiler'), findsOneWidget);
      expect(find.text('Kategoriler'), findsNothing);
    });

    testWidgets('başka rolün yetkisi değişince oturum yeniden okunmaz', (
      tester,
    ) async {
      await ac(tester, Rol.kurum);
      final once = sahte.profil.okunma;
      await tester.bas(dugme(Yetki.soruYanitla));
      await tester.bas(find.text('Kaldır'));
      expect(sahte.profil.okunma, once);
    });
  });

  testWidgets(
    'G22 kurumdan ihale açma kaldırılınca düğme, uygulama ön plana gelince '
    'kaybolur',
    (tester) async {
      sahte
        ..auth.kullaniciId = 'kurum1'
        ..hesap(Rol.kurum);
      await sahte.ac(tester);
      await tester.bas(find.text('İhalelerim'));
      expect(find.text('İhale aç'), findsOneWidget);

      sahte.hesap(
        Rol.kurum,
        yetkiler: rolYetkileri()[Rol.kurum]!..remove(Yetki.ihaleYaz),
      );
      await tester.onPlanaGel();
      expect(find.text('İhale aç'), findsNothing);
      expect(find.text('İhalelerim'), findsNothing);
    },
  );

  for (final rol in Rol.values) {
    ekranKurallari(
      'E27 Roller ve Yetkiler, ${rol.ad}',
      (tester) => ac(tester, rol),
    );
  }
}
