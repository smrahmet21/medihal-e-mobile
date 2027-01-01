import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/profil.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/sehir.dart';

void main() {
  group('Profil.fromJson', () {
    const tam = {
      'id': '4f1c',
      'rol_kodu': 'firma',
      'ad_soyad': 'Ayşe Yılmaz',
      'eposta': 'ayse@ornek.test',
      'telefon': '0532 123 45 67',
      'vergi_no': '1234567890',
      'durum': 'askida',
      'durum_notu': 'Belge eksik.',
    };

    test('bütün alanları doğru sütundan okur', () {
      final profil = Profil.fromJson(tam);
      expect(profil.id, '4f1c');
      expect(profil.rol, Rol.firma);
      expect(profil.adSoyad, 'Ayşe Yılmaz');
      expect(profil.eposta, 'ayse@ornek.test');
      expect(profil.telefon, '0532 123 45 67');
      expect(profil.vergiNo, '1234567890');
      expect(profil.durum, HesapDurumu.askida);
      expect(profil.durumNotu, 'Belge eksik.');
    });

    test('boş olabilen alanları null okur', () {
      final profil = Profil.fromJson({
        ...tam,
        'telefon': null,
        'vergi_no': null,
        'durum_notu': null,
      });
      expect(profil.telefon, isNull);
      expect(profil.vergiNo, isNull);
      expect(profil.durumNotu, isNull);
    });

    test('tanımadığı rolü sessizce kabul etmez', () {
      expect(
        () => Profil.fromJson({...tam, 'rol_kodu': 'misafir'}),
        throwsArgumentError,
      );
    });
  });

  test('Sehir.fromJson', () {
    final sehir = Sehir.fromJson({'id': 34, 'ad': 'İstanbul'});
    expect((sehir.id, sehir.ad), (34, 'İstanbul'));
  });

  test('enum değerleri veritabanındaki kodlarla aynıdır', () {
    // Kaynak: 0001_tablolar.sql check kısıtları ve ozel.ihale_durumu.
    for (final kod in ['yonetici', 'kurum', 'firma', 'denetci']) {
      expect(Rol.koddan(kod).name, kod);
    }
    for (final kod in ['beklemede', 'onayli', 'askida']) {
      expect(HesapDurumu.koddan(kod).name, kod);
    }
    for (final kod in ['iptal', 'yakinda', 'acik', 'kapali']) {
      expect(IhaleDurumu.koddan(kod).name, kod);
    }
    expect(Rol.values, hasLength(4));
    expect(HesapDurumu.values, hasLength(3));
    expect(IhaleDurumu.values, hasLength(4));
  });
}
