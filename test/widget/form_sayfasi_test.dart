import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/dogrulama.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/widgets/form_sayfasi.dart';

import '../destek/ekran.dart';

void main() {
  const kuralMesaji = 'Son tarih yayın tarihinden önce olamaz.';

  /// Formu, geri dönülebilecek bir sayfanın üstünde açar.
  Future<void> ac(
    WidgetTester tester,
    Future<void> Function() gonder, {
    int alanSayisi = 1,
  }) async {
    await tester.pumpWidget(
      temali(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => FormSayfasi(
                    baslik: 'Deneme formu',
                    gonderMetni: 'Kaydet',
                    gonder: gonder,
                    alanlar: [
                      for (var i = 1; i <= alanSayisi; i++)
                        TextFormField(
                          key: ValueKey(i),
                          decoration: InputDecoration(labelText: 'Başlık $i'),
                          validator: Dogrulama.baslik,
                        ),
                    ],
                  ),
                ),
              ),
              child: const Text('Formu aç'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Formu aç'));
    await tester.pumpAndSettle();
  }

  testWidgets('hata gönderince görünür, düzeltince silinir', (tester) async {
    var gonderildi = 0;
    await ac(tester, () async => gonderildi++);
    final hata = find.text('Başlık 3 ile 150 karakter arasında olmalı.');

    await tester.enterText(find.byType(TextFormField), 'ab');
    await tester.pump();
    expect(hata, findsNothing);

    await tester.tap(anaDugme);
    await tester.pumpAndSettle();
    expect(hata, findsOneWidget);
    expect(gonderildi, 0);

    await tester.enterText(find.byType(TextFormField), 'abc');
    await tester.pump();
    expect(hata, findsNothing);

    await tester.tap(anaDugme);
    await tester.pumpAndSettle();
    expect(gonderildi, 1);
  });

  testWidgets('gönderirken düğme kapanır, sunucu hatası yazılanı silmez', (
    tester,
  ) async {
    final sunucu = Completer<void>();
    var istek = 0;
    await ac(tester, () {
      istek++;
      return sunucu.future;
    });
    await tester.enterText(find.byType(TextFormField), 'Eldiven alımı');
    await tester.tap(anaDugme);
    await tester.pump();

    expect(tester.widget<FilledButton>(anaDugme).enabled, isFalse);
    await tester.tap(anaDugme, warnIfMissed: false);
    expect(istek, 1);

    sunucu.completeError(const KuralHatasi(kuralMesaji, 'G5'));
    await tester.pumpAndSettle();
    expect(find.text(kuralMesaji), findsOneWidget);
    expect(find.text('Eldiven alımı'), findsOneWidget);
    expect(tester.widget<FilledButton>(anaDugme).enabled, isTrue);
  });

  testWidgets('değişmemiş form sormadan kapanır', (tester) async {
    await ac(tester, () async {});
    await tester.geri();
    expect(find.text('Formu aç'), findsOneWidget);
  });

  testWidgets('değiştirilmiş form kapatılırken sorar', (tester) async {
    await ac(tester, () async {});
    await tester.enterText(find.byType(TextFormField), 'Eldiven alımı');
    await tester.pump();

    await tester.geri();
    await tester.tap(find.text('Devam et'));
    await tester.pumpAndSettle();
    expect(find.text('Eldiven alımı'), findsOneWidget);

    await tester.geri();
    await tester.tap(find.text('Çık'));
    await tester.pumpAndSettle();
    expect(find.text('Formu aç'), findsOneWidget);
  });

  testWidgets('görünmeyen hatalı alana kaydırılır', (tester) async {
    tester.darEkran();
    await ac(tester, () async {}, alanSayisi: 12);
    await tester.scrollUntilVisible(
      anaDugme,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(anaDugme);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(const ValueKey(1))).top, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('geniş ekranda form 560 dp genişliğini geçmez', (tester) async {
    tester.ekranBoyutu(const Size(1000, 800));
    await ac(tester, () async {});
    expect(tester.getSize(find.byType(TextFormField)).width, 560);
  });
}
