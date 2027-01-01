import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/dogrulama.dart';

typedef Kontrol = String? Function(String?);

void main() {
  /// Her sınırın altını, kendisini ve üstünü dener.
  void uzunlukSiniri(String ad, Kontrol kontrol, int enAz, int enCok) {
    test('$ad $enAz ile $enCok karakter arasındadır', () {
      expect(kontrol('a' * (enAz - 1)), contains('$enAz ile $enCok'));
      expect(kontrol('a' * enAz), isNull);
      expect(kontrol('a' * enCok), isNull);
      expect(kontrol('a' * (enCok + 1)), contains('$enAz ile $enCok'));
      expect(kontrol(null), isNotNull);
      expect(kontrol('   '), isNotNull);
      expect(
        kontrol('  ${'a' * enCok}\n'),
        isNull,
        reason: 'baştaki ve sondaki boşluk sayılmaz',
      );
      expect(
        kontrol('😀' * enCok),
        isNull,
        reason: 'veritabanı emojiyi tek karakter sayar',
      );
    });
  }

  uzunlukSiniri('G1 başlık', Dogrulama.baslik, 3, 150);
  uzunlukSiniri('G2 açıklama', Dogrulama.aciklama, 10, 2000);
  uzunlukSiniri('kategori adı', Dogrulama.kategoriAdi, 2, 40);
  uzunlukSiniri('ürün türü adı', Dogrulama.urunTuruAdi, 2, 60);
  uzunlukSiniri('ürün adı', Dogrulama.urunAdi, 2, 120);
  uzunlukSiniri('ürün açıklaması', Dogrulama.urunAciklamasi, 1, 500);
  uzunlukSiniri('ad soyad', Dogrulama.adSoyad, 2, 120);
  uzunlukSiniri('kurum adı', Dogrulama.kurumAdi, 2, 120);
  uzunlukSiniri('firma adı', Dogrulama.firmaAdi, 2, 120);
  uzunlukSiniri('G23 şart', Dogrulama.sart, 3, 300);
  uzunlukSiniri('soru', Dogrulama.soru, 10, 500);
  uzunlukSiniri('yanıt', Dogrulama.yanit, 1, 1000);
  uzunlukSiniri('G16 gerekçe', Dogrulama.gerekce, 10, 500);
  uzunlukSiniri('G19 iptal nedeni', Dogrulama.iptalNedeni, 10, 500);
  uzunlukSiniri('G20 askı nedeni', Dogrulama.askiNedeni, 5, 300);

  void enCok(String ad, Kontrol kontrol, int sinir) {
    test('$ad boş olabilir, en çok $sinir karakterdir', () {
      expect(kontrol(null), isNull);
      expect(kontrol('   '), isNull);
      expect(kontrol('😀' * sinir), isNull);
      expect(kontrol('a' * (sinir + 1)), contains('en çok $sinir karakter'));
    });
  }

  enCok('adres', Dogrulama.adres, 300);
  enCok('teklif açıklaması', Dogrulama.teklifAciklamasi, 1000);
  enCok('G23 şart açıklaması', Dogrulama.sartAciklamasi, 300);
  enCok('tanıtım', Dogrulama.tanitim, 1000);

  test('uzunluk mesajı alanı ve sınırı söyler', () {
    expect(
      Dogrulama.baslik('ab'),
      'Başlık 3 ile 150 karakter arasında olmalı.',
    );
  });

  void degerler(
    String ad,
    Kontrol kontrol, {
    required List<String?> gecerli,
    required List<String?> gecersiz,
  }) {
    group(ad, () {
      for (final deger in gecerli) {
        test('"$deger" kabul edilir', () => expect(kontrol(deger), isNull));
      }
      for (final deger in gecersiz) {
        test('"$deger" reddedilir', () => expect(kontrol(deger), isNotNull));
      }
    });
  }

  degerler(
    'G9 miktar',
    Dogrulama.miktar,
    gecerli: ['1', '5000', '1000000', ' 12 '],
    gecersiz: [null, '', '0', '1000001', '-1', '5.000', '1,5', 'beş', '9' * 30],
  );

  degerler(
    'G12 birim fiyat',
    Dogrulama.birimFiyat,
    gecerli: ['0,01', '48,50', '10000000', '10000000,00'],
    gecersiz: [null, '', '0', '0,00', '10000000,01', '1.250,00', '48,505'],
  );

  degerler(
    'teslim günü',
    Dogrulama.teslimGunu,
    gecerli: ['1', '365'],
    gecersiz: [null, '', '0', '366', '-3', '2,5'],
  );

  degerler(
    'e-posta',
    Dogrulama.eposta,
    gecerli: ['firma1@ornek.test', ' ad.soyad@hastane.gov.tr '],
    gecersiz: [null, '', 'ad', 'ad@', '@ornek.test', 'ad@ornek', 'a b@c.com'],
  );

  degerler(
    'şifre',
    Dogrulama.sifre,
    gecerli: ['a' * 8, 'a' * 9, ' ' * 8],
    gecersiz: [null, '', 'a' * 7],
  );

  degerler(
    'vergi numarası',
    Dogrulama.vergiNo,
    gecerli: ['1234567890', ' 1234567890 '],
    gecersiz: [null, '', '123456789', '12345678901', '12345678a0'],
  );

  degerler(
    'telefon',
    Dogrulama.telefon,
    gecerli: [null, '', '0532123456', '+90 532 123 45 67', '1' * 20],
    gecersiz: ['123456789', '1' * 21, '0532-123-45-67', '0532 abc 45 67'],
  );

  group('tarihler', () {
    final ocak4 = DateTime(2027, 1, 4);

    test('G4 ikisi de zorunludur', () {
      expect(Dogrulama.tarihler(null, ocak4), isNotNull);
      expect(Dogrulama.tarihler(ocak4, null), isNotNull);
    });

    test('G5 son tarih aynı gün olabilir, önce olamaz', () {
      expect(Dogrulama.tarihler(ocak4, DateTime(2027, 1, 3)), isNotNull);
      expect(Dogrulama.tarihler(ocak4, ocak4), isNull);
      expect(Dogrulama.tarihler(ocak4, DateTime(2027, 1, 5)), isNull);
      expect(
        Dogrulama.tarihler(DateTime(2027, 1, 4, 15), ocak4),
        isNull,
        reason: 'saat karşılaştırılmaz',
      );
    });

    test('G8 yıl 2000 ile 2100 arasındadır', () {
      final ilkGun = DateTime(2000);
      final sonGun = DateTime(2100, 12, 31);
      expect(Dogrulama.tarihler(ilkGun, sonGun), isNull);
      expect(Dogrulama.tarihler(DateTime(1999, 12, 31), sonGun), isNotNull);
      expect(Dogrulama.tarihler(ilkGun, DateTime(2101)), isNotNull);
    });
  });
}
