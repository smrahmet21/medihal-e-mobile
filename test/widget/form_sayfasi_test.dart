import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/dogrulama.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/widgets/form_sayfasi.dart';
import 'package:medihale_mobil/widgets/onay_penceresi.dart';

import '../destek/ekran.dart';

void main() {
  const kuralMesaji = 'Son tarih yayın tarihinden önce olamaz.';

  /// Formu, geri dönülebilecek bir sayfanın üstünde açar.
  Future<void> ac(
    WidgetTester tester,
    Future<void> Function() gonder, {
    int alanSayisi = 1,
    Future<void> Function()? sil,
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
                    ikinciIslem: sil == null
                        ? null
                        : (
                            metin: 'Kaydı sil',
                            onay: const OnayPenceresi(
                              baslik: 'Silinsin mi?',
                              mesaj: 'Geri alınamaz.',
                              onayMetni: 'Sil',
                            ),
                            calistir: sil,
                          ),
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

  testWidgets(
    'ikinci işlem alanları kontrol etmez, sürerken iki düğme kapalıdır',
    (tester) async {
      final sunucu = Completer<void>();
      await ac(tester, () async {}, sil: () => sunucu.future);
      final silDugmesi = find.byType(OutlinedButton);
      await tester.bas(silDugmesi);
      await tester.tap(find.text('Sil'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<OutlinedButton>(silDugmesi).enabled, isFalse);
      expect(tester.widget<FilledButton>(anaDugme).enabled, isFalse);

      sunucu.completeError(const KuralHatasi('Kayıt silinemez.'));
      await tester.pumpAndSettle();
      expect(find.text('Kayıt silinemez.'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(silDugmesi).enabled, isTrue);
    },
  );

  testWidgets('onayı olmayan ikinci işlem sormadan çalışır', (tester) async {
    var calisti = 0;
    await tester.pumpWidget(
      temali(
        FormSayfasi(
          gonderMetni: 'Kaydet',
          gonder: () async {},
          ikinciIslem: (
            metin: 'Aktif yap',
            onay: null,
            calistir: () async => calisti++,
          ),
          alanlar: const [],
        ),
      ),
    );
    await tester.bas(find.text('Aktif yap'));
    expect(calisti, 1);
  });

  group('alttan açılan form', () {
    Future<void> alttanAc(WidgetTester tester) async {
      await tester.pumpWidget(
        temali(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => formuAlttanAc(
                  context,
                  FormSayfasi(
                    alttan: true,
                    baslik: 'Kısa form',
                    gonderMetni: 'Kaydet',
                    gonder: () async => formuKapat(context, 'Kaydedildi.'),
                    alanlar: [
                      TextFormField(
                        decoration: const InputDecoration(labelText: 'Ad'),
                      ),
                    ],
                  ),
                ),
                child: const Text('Formu aç'),
              ),
            ),
          ),
        ),
      );
      await tester.bas(find.text('Formu aç'));
    }

    testWidgets('ekranı kaplamaz, kaydedince kapanır', (tester) async {
      tester.ekranBoyutu(const Size(360, 640));
      await alttanAc(tester);
      expect(
        tester.getSize(find.byType(FormSayfasi)).height,
        lessThan(320),
        reason: 'içeriği kadar yer tutar',
      );
      await tester.bas(anaDugme);
      expect(find.text('Kısa form'), findsNothing);
      expect(find.text('Kaydedildi.'), findsOneWidget);
    });

    testWidgets('klavye açılınca düğme klavyenin üstünde kalır', (
      tester,
    ) async {
      tester.ekranBoyutu(const Size(360, 640));
      await alttanAc(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(anaDugme).bottom, lessThanOrEqualTo(340));
    });

    for (final (yol, kapat) in <(String, Future<void> Function(WidgetTester))>[
      ('dışına dokununca', (t) => t.tapAt(const Offset(180, 20))),
      (
        'aşağı sürükleyince',
        (t) => t.drag(find.text('Kısa form'), const Offset(0, 500)),
      ),
      ('geri tuşuyla', (t) => t.geri()),
    ]) {
      testWidgets('yazılan varken $yol sorar', (tester) async {
        tester.ekranBoyutu(const Size(360, 640));
        await alttanAc(tester);
        await tester.yaz('Ad', 'Eldiven');
        await kapat(tester);
        await tester.pumpAndSettle();
        expect(find.text('Yazdıklarınız silinsin mi?'), findsOneWidget);

        await tester.bas(find.text('Devam et'));
        expect(find.text('Eldiven'), findsOneWidget);
      });
    }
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
