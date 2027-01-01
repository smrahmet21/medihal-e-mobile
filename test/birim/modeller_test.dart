import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/firma.dart';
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

  group('Firma', () {
    Map<String, dynamic> kategori(int id, String ad) => {
      'id': id,
      'ad': ad,
      'renk': '#0F6B70',
      'gorsel': null,
      'aktif': true,
    };

    Firma firma(
      String ad, {
      int sehirId = 34,
      List<Map<String, dynamic>> kategoriler = const [],
    }) => Firma.fromJson({
      'id': ad,
      'ad': ad,
      'sehir_id': sehirId,
      'sehir': {'ad': 'Şehir $sehirId'},
      'tanitim': '',
      'urun': [
        for (final kategori in kategoriler) {'kategori': kategori},
      ],
    });

    test(
      'kategoriler ürünlerden toplanır, her biri bir kez ve sıralı gelir',
      () {
        final okunan = firma(
          'Işık Medikal',
          kategoriler: [
            kategori(2, 'Laboratuvar'),
            kategori(1, 'İlaç'),
            kategori(2, 'Laboratuvar'),
          ],
        );
        expect(okunan.urunSayisi, 3);
        expect(
          [for (final k in okunan.kategoriler) k.ad],
          ['İlaç', 'Laboratuvar'],
        );
        expect((okunan.sehirId, okunan.sehirAdi), (34, 'Şehir 34'));
      },
    );

    test('suz: arama, kategori ve şehir birlikte uygulanır', () {
      final firmalar = [
        firma('Işık Medikal', kategoriler: [kategori(1, 'İlaç')]),
        firma('İnci Sağlık', sehirId: 6, kategoriler: [kategori(1, 'İlaç')]),
        firma('Yeni Firma', sehirId: 6),
      ];
      List<String> bulunan({
        String arama = '',
        int? kategoriId,
        int? sehirId,
      }) => [
        for (final firma in firmalar.suz(
          arama: arama,
          kategoriId: kategoriId,
          sehirId: sehirId,
        ))
          firma.ad,
      ];

      expect(bulunan(), hasLength(3));
      expect(bulunan(arama: ' IŞIK '), ['Işık Medikal']);
      expect(bulunan(arama: 'inci'), ['İnci Sağlık']);
      expect(bulunan(sehirId: 6), ['İnci Sağlık', 'Yeni Firma']);
      expect(bulunan(kategoriId: 1), ['Işık Medikal', 'İnci Sağlık']);
      expect(bulunan(kategoriId: 1, sehirId: 6), ['İnci Sağlık']);
      expect(bulunan(arama: 'ışık', sehirId: 6), isEmpty);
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
