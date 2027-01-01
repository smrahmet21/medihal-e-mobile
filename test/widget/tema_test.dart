import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/tema.dart';
import 'package:medihale_mobil/widgets/etiketler.dart';

import '../destek/dokuman.dart';
import '../destek/ekran.dart';

void main() {
  test('renkler docs/05 tablosuyla aynıdır', () {
    const durum = DurumRenkleri();
    List<Color> ikili(EtiketRengi renk) => [renk.zemin, renk.yazi];
    final beklenen = {
      for (final MapEntry(key: ad, value: kodlar) in renkTablosu().entries)
        ad: kodlar.map(Renkler.koddan).toList(),
    };
    expect({
      'koyu': [Renkler.koyu],
      'ana': [Renkler.ana],
      'vurgu': [Renkler.vurgu],
      'zemin': [Renkler.zemin],
      'açık': [Renkler.acik],
      'yazı': [Renkler.yazi],
      'soluk': [Renkler.soluk],
      'çizgi': [Renkler.cizgi],
      'Açık': ikili(durum.acik),
      'Yakında': ikili(durum.yakinda),
      'Kapalı': ikili(durum.kapali),
      'İptal': ikili(durum.iptal),
    }, beklenen);
  });

  test('seçilebilen kategori renkleri docs/04 tablosuyla aynıdır', () {
    expect(
      Renkler.kategoriler.keys,
      unorderedEquals(kategoriRenkleri().values),
    );
  });

  testWidgets('düğmeler görünürde de en az 48 dp yüksekliktedir', (
    tester,
  ) async {
    await tester.pumpWidget(
      temali(
        Scaffold(
          body: Column(
            children: [
              FilledButton(onPressed: () {}, child: const Text('Dolu')),
              OutlinedButton(onPressed: () {}, child: const Text('Çerçeveli')),
              TextButton(onPressed: () {}, child: const Text('Yazı')),
            ],
          ),
        ),
      ),
    );
    for (final tur in [FilledButton, OutlinedButton, TextButton]) {
      // Flutter küçük düğmenin dokunma alanını görünmez biçimde 48 dp yapar, bu yüzden çizilen kısım ölçülür.
      final cizilen = find.descendant(
        of: find.byType(tur),
        matching: find.byType(Material),
      );
      expect(
        tester.getSize(cizilen).height,
        greaterThanOrEqualTo(48),
        reason: '$tur',
      );
    }
  });

  ekranKurallari('kategori etiketleri', (tester) async {
    final renkler = kategoriRenkleri();
    expect(renkler, hasLength(6));
    await tester.pumpWidget(
      temali(
        Scaffold(
          body: Wrap(
            children: [
              for (final MapEntry(key: ad, value: renk) in renkler.entries)
                KategoriEtiketi(ad: ad, renk: renk),
            ],
          ),
        ),
      ),
    );
  });
}
