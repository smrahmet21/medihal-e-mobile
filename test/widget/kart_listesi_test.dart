import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/widgets/kart_listesi.dart';

import '../destek/ekran.dart';

void main() {
  Widget liste(int kart) => temali(
    Scaffold(
      body: KartListesi(
        yenile: () async {},
        gruplar: [
          (
            baslik: const Text('Başlık'),
            kartlar: [
              for (var i = 1; i <= kart; i++)
                Card(key: ValueKey(i), child: Text('Kart $i\n' * i)),
            ],
          ),
        ],
      ),
    ),
  );

  Rect yer(WidgetTester tester, int sira) =>
      tester.getRect(find.byKey(ValueKey(sira)));

  for (final (genislik, sutun) in [(360.0, 1), (599.0, 1), (600.0, 2)]) {
    testWidgets('K4 $genislik dp genişlikte $sutun sütun', (tester) async {
      tester.ekranBoyutu(Size(genislik, 800));
      await tester.pumpWidget(liste(3));
      final yanYana = yer(tester, 1).top == yer(tester, 2).top;
      expect(yanYana, sutun == 2);
      expect(yer(tester, 3).left, 16);
    });
  }

  testWidgets('yan yana kartların boyu eşittir', (tester) async {
    tester.ekranBoyutu(const Size(800, 800));
    await tester.pumpWidget(liste(2));
    expect(yer(tester, 1).height, yer(tester, 2).height);
    expect(yer(tester, 1).width, yer(tester, 2).width);
  });
}
