import 'dart:io';

/// Biçim, kod denetimi ve bütün testleri sırayla çalıştırır, sonunda kapsamı yazar.
///
/// dart run tool/testler.dart            hepsi, env/test.json gerekir
/// dart run tool/testler.dart --yerel    backend testleri olmadan, internet gerekmez
Future<void> main(List<String> girdiler) async {
  final yerel = girdiler.contains('--yerel');
  if (girdiler.any((g) => g != '--yerel')) {
    stderr.writeln('Kullanım: dart run tool/testler.dart [--yerel]');
    exit(64);
  }
  if (!yerel && !File(_ortam).existsSync()) {
    stderr.writeln(
      '$_ortam yok. Oluşturun veya --yerel ile backend testlerini atlayın.',
    );
    exit(78);
  }

  const yerelKapsam = 'coverage/yerel.info';
  const backendKapsam = 'coverage/backend.info';
  final adimlar = <(String, String, List<String>)>[
    (
      'Biçim',
      'dart',
      ['format', '--output=none', '--set-exit-if-changed', '.'],
    ),
    ('Kod denetimi', 'flutter', ['analyze']),
    (
      'Birim ve widget testleri',
      'flutter',
      [
        'test',
        '--exclude-tags=backend',
        '--reporter=failures-only',
        '--coverage',
        '--coverage-path=$yerelKapsam',
      ],
    ),
    if (!yerel)
      (
        'Backend testleri',
        'flutter',
        [
          'test',
          'test/backend',
          '--dart-define-from-file=$_ortam',
          // Testler aynı örnek hesapları kullandığı için dosyalar sırayla çalışır.
          '--concurrency=1',
          '--reporter=failures-only',
          '--coverage',
          '--coverage-path=$backendKapsam',
        ],
      ),
  ];

  final kalanlar = <String>[];
  for (final (ad, komut, secenekler) in adimlar) {
    stdout.writeln('\n== $ad');
    final surec = await Process.start(
      komut,
      secenekler,
      mode: ProcessStartMode.inheritStdio,
      runInShell: true,
    );
    if (await surec.exitCode != 0) kalanlar.add(ad);
  }

  _kapsamYaz([yerelKapsam, if (!yerel) backendKapsam]);
  stdout.writeln(
    kalanlar.isEmpty
        ? '\nSonuç: bütün adımlar geçti.'
        : '\nSonuç: KALDI: ${kalanlar.join(', ')}',
  );
  exitCode = kalanlar.isEmpty ? 0 : 1;
}

const _ortam = 'env/test.json';

/// Satır, iki ölçümün herhangi birinde çalıştıysa kapsanmış sayılır.
void _kapsamYaz(List<String> raporlar) {
  final dosyalar = <String, Map<int, bool>>{};
  for (final rapor in raporlar) {
    final dosya = File(rapor);
    if (!dosya.existsSync()) continue;
    var satirlar = <int, bool>{};
    for (final kayit in dosya.readAsLinesSync()) {
      if (kayit.startsWith('SF:')) {
        final ad = kayit.substring(3).replaceAll(r'\', '/');
        satirlar = dosyalar.putIfAbsent(ad, () => {});
      } else if (kayit.startsWith('DA:')) {
        final [no, sayi, ...] = kayit.substring(3).split(',');
        final satir = int.parse(no);
        satirlar[satir] = (satirlar[satir] ?? false) || int.parse(sayi) > 0;
      }
    }
  }

  stdout.writeln('\n== Kapsam');
  final klasorler = <String, (int, int)>{};
  for (final MapEntry(key: ad, value: satirlar) in dosyalar.entries) {
    final klasor = ad.split('/').take(2).join('/');
    final (kapsanan, toplam) = klasorler[klasor] ?? (0, 0);
    klasorler[klasor] = (
      kapsanan + satirlar.values.where((calisti) => calisti).length,
      toplam + satirlar.length,
    );
  }
  var (butunKapsanan, butunToplam) = (0, 0);
  for (final ad in klasorler.keys.toList()..sort()) {
    final (kapsanan, toplam) = klasorler[ad]!;
    butunKapsanan += kapsanan;
    butunToplam += toplam;
    stdout.writeln(_kapsamSatiri(ad, kapsanan, toplam));
  }
  stdout.writeln(_kapsamSatiri('Toplam', butunKapsanan, butunToplam));
}

String _kapsamSatiri(String ad, int kapsanan, int toplam) {
  final yuzde = toplam == 0 ? 0 : 100 * kapsanan ~/ toplam;
  return '${ad.padRight(22)} ${'%$yuzde'.padLeft(5)}   $kapsanan/$toplam satır';
}
