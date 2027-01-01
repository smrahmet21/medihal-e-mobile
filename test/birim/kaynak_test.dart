import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Çalışan uygulamada görünmeyen kurallar: kaynak kodda ne geçmemeli, doküman hangi dosyayı gösteriyor.
void main() {
  final kaynaklar = {
    for (final dosya in Directory('lib').listSync(recursive: true))
      if (dosya is File && dosya.path.endsWith('.dart'))
        dosya.path.replaceAll(r'\', '/'): dosya.readAsLinesSync(),
  };

  /// `dosya:satır` listesi. [haric] içindeki yollarla başlayan dosyalara bakılmaz.
  List<String> gecenler(RegExp desen, {List<String> haric = const []}) => [
    for (final MapEntry(key: ad, value: satirlar) in kaynaklar.entries)
      if (!haric.any(ad.startsWith))
        for (final (i, satir) in satirlar.indexed)
          if (desen.hasMatch(satir)) '$ad:${i + 1}',
  ];

  group('lib/ içinde geçmez', () {
    for (final (kural, desen, haric) in <(String, RegExp, List<String>)>[
      ('gizli anahtar', RegExp('secret|service_role|SECRET_KEY'), []),
      ('K6 ekrana ve loga yazma', RegExp(r'\b(print|debugPrint|log)\('), []),
      (
        'K3 ondalık sayıyla para',
        RegExp(
          r'double\.(parse|tryParse)|[^~]/ ?100\b'
          r'|double.*(kurus|fiyat|toplam)|(kurus|fiyat|toplam).*double',
          caseSensitive: false,
        ),
        [],
      ),
      (
        'K7 örnek veri',
        RegExp('ornek|örnek |dummy|sahte', caseSensitive: false),
        [],
      ),
      (
        'G6 HTML ve bağlantı çalıştırma',
        RegExp('html|linkify|url_launcher|WebView', caseSensitive: false),
        [],
      ),
      ('eski Material paketi', RegExp('package:flutter/material.dart'), []),
      (
        'services/ ve repositories/ dışında Supabase',
        RegExp('package:supabase'),
        // Gelen hatayı Türkçe mesaja çevirmek için yalnızca hata türlerini tanır.
        ['lib/services/', 'lib/repositories/', 'lib/core/hatalar.dart'],
      ),
      (
        'repositories/ dışında tablo ve fonksiyon adı',
        RegExp(r"\.(from|rpc)(<[^(]*>)?\(\s*'"),
        ['lib/repositories/'],
      ),
      (
        'tarih seçici dışında telefonun saati',
        RegExp(r'DateTime\.now\('),
        [
          'lib/screens/ihale/ihale_formu_screen.dart',
          'lib/screens/denetim/kayitlar_screen.dart',
        ],
      ),
    ]) {
      test(kural, () => expect(gecenler(desen, haric: haric), isEmpty));
    }

    test('arama gerçekten dosyalara bakıyor', () {
      expect(kaynaklar.length, greaterThan(100));
      expect(gecenler(RegExp(r"\.from\('teklif_ozeti'\)")), isNotEmpty);
    });
  });

  test('docs/07 tablosundaki her dosya ve klasör vardır', () {
    final adlar = <String>{};
    final eksikler = <String>[];
    for (final satir in File(
      'docs/07-traceability.md',
    ).readAsLinesSync().where((s) => s.startsWith('|'))) {
      // `test/birim/a_test.dart`, `b_test.dart`: ikinci ad ilkinin klasöründedir.
      var klasor = '';
      for (final eslesme in RegExp('`([^`]+)`').allMatches(satir)) {
        final ad = eslesme[1]!;
        final kuralTesti = RegExp(r'^(birim|widget|backend)/\w+_test$')
            .hasMatch(ad);
        if (!kuralTesti && !ad.endsWith('.dart') && !ad.endsWith('/')) continue;
        if (ad.contains('/') && !kuralTesti) {
          klasor = ad.substring(0, ad.lastIndexOf('/') + 1);
        }
        adlar.add(ad);
        final yollar = [
          if (kuralTesti) 'test/$ad.dart',
          for (final kok in ['', 'lib/', 'lib/core/']) ...[
            '$kok$ad',
            '$kok$klasor$ad',
          ],
        ];
        if (!yollar.any((yol) => FileSystemEntity.typeSync(yol) != .notFound)) {
          eksikler.add(ad);
        }
      }
    }
    expect(adlar.length, greaterThan(50));
    expect(eksikler, isEmpty);
  });
}
