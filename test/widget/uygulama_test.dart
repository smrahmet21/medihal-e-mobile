import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/uygulama.dart';

void main() {
  testWidgets('uygulama Türkçe açılır ve adını gösterir', (tester) async {
    await tester.pumpWidget(const Uygulama());
    await tester.pumpAndSettle();

    final ad = find.text('MEDİHAL-E');
    expect(ad, findsOneWidget);

    final baglam = tester.element(ad);
    expect(Localizations.localeOf(baglam), const Locale('tr', 'TR'));
    expect(MaterialLocalizations.of(baglam).cancelButtonLabel, 'İptal');
  });
}
