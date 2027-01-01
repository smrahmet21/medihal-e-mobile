import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:medihale_mobil/core/bicim.dart';
import 'package:medihale_mobil/core/hatalar.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  group('G12 K3 paraOku', () {
    const kabul = {
      '48,50': 4850,
      '48.5': 4850,
      '48,5': 4850,
      '48.50': 4850,
      '48': 4800,
      ' 48,50 ': 4850,
      '0,01': 1,
      '0,07': 7,
      '10000000': 1000000000,
      // double ile 1.15 * 100 işlemi 114.99999999999999 verir, kuruş kaybolur.
      '1,15': 115,
      '4,35': 435,
      '8191,99': 819199,
    };
    kabul.forEach((metin, kurus) {
      test('"$metin" $kurus kuruştur', () => expect(paraOku(metin), kurus));
    });

    const ret = [
      '1.250,00',
      '1.250',
      '48,505',
      '-5',
      '+5',
      '',
      '   ',
      'abc',
      '48,',
      ',50',
      '4 8',
      '48 TL',
      '1e3',
      '٤٨',
      '99999999999999999999',
    ];
    for (final metin in ret) {
      test('"$metin" kabul edilmez', () {
        expect(
          () => paraOku(metin),
          throwsA(isA<KuralHatasi>().having((h) => h.kural, 'kural', 'G12')),
        );
      });
    }

    test('K6 hata mesajı yazılan tutarı içermez', () {
      expect(
        () => paraOku('1.234,56'),
        throwsA(
          isA<KuralHatasi>().having(
            (h) => h.mesaj,
            'mesaj',
            isNot(contains('234')),
          ),
        ),
      );
    });
  });

  test('paraYaz binlik ayırıcı ve iki kuruş hanesi kullanır', () {
    expect(paraYaz(22500000), '225.000,00 TL');
    expect(paraYaz(4850), '48,50 TL');
    expect(paraYaz(7), '0,07 TL');
    expect(paraYaz(0), '0,00 TL');
    // 1.000.000 adet × 10.000.000 TL, sistemdeki en büyük toplam.
    expect(paraYaz(1000000000000000), '10.000.000.000.000,00 TL');
  });

  test('sayiYaz binlik ayırıcı kullanır', () {
    expect(sayiYaz(0), '0');
    expect(sayiYaz(999), '999');
    expect(sayiYaz(5000), '5.000');
    expect(sayiYaz(1000000), '1.000.000');
  });

  test('tutarYaz, paraOku ile geri okunan metni yazar', () {
    for (final (kurus, metin) in [
      (1, '0,01'),
      (4850, '48,50'),
      (125005, '1250,05'),
      (1000000000, '10000000,00'),
    ]) {
      expect(tutarYaz(kurus), metin);
      expect(paraOku(metin), kurus);
    }
  });

  test('zamanYaz günü ve saati yazar', () {
    expect(zamanYaz(DateTime(2027, 1, 4, 9, 5)), '4 Ocak 2027 09:05');
  });

  test('saatYaz ve ayYaz', () {
    expect(saatYaz(DateTime(2027, 1, 4, 9, 5)), '09:05');
    expect(ayYaz(DateTime(2027, 2)), 'Şub 2027');
    expect(ayYaz(DateTime(2026, 8)), 'Ağu 2026');
  });

  test('ondalikYaz virgül ve tek hane kullanır', () {
    expect(ondalikYaz(2.5), '2,5');
    expect(ondalikYaz(3), '3,0');
    expect(ondalikYaz(1234.5), '1234,5');
  });

  test('gunKodu veritabanının beklediği biçimdedir, saati atar', () {
    expect(gunKodu(DateTime(2027, 1, 4, 23, 59)), '2027-01-04');
  });

  test('tarihYaz ayı Türkçe yazar', () {
    expect(tarihYaz(DateTime(2027, 1, 4)), '4 Ocak 2027');
    expect(tarihYaz(DateTime(2027, 8, 31)), '31 Ağustos 2027');
  });

  test('G7 turkceKucult büyük İ ve I harflerini ayırır', () {
    expect(turkceKucult('İHALE'), 'ihale');
    expect(turkceKucult('ILIK SIVI'), 'ılık sıvı');
    expect(turkceKucult('ŞIRINGA ÇÖĞÜ'), 'şırınga çöğü');
    expect(turkceKucult('İ').length, 1);
  });

  test('turkceKarsilastir Türk alfabesine göre sıralar', () {
    const sirali = [
      'Ankara',
      'Cizre',
      'Çorum',
      'Ispartakule',
      'İzmir',
      'Kırıkkale',
      'Kilis',
      'Ordu',
      'Ödemiş',
      'Sivas',
      'Siverek',
      'Şırnak',
      'Uşak',
      'Ünye',
    ];
    expect([...sirali.reversed]..sort(turkceKarsilastir), sirali);
    expect(turkceKarsilastir('VAN', 'van'), 0);
    expect(turkceKarsilastir('Kars', 'Karsıyaka'), isNegative);
  });
}
