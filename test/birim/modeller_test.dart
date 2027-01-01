import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/ana_sayfa_ozeti.dart';
import 'package:medihale_mobil/models/bildirim.dart';
import 'package:medihale_mobil/models/firma.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/ihale_sorusu.dart';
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

  group('Bildirim', () {
    const satir = {
      'id': 'b1',
      'ihale_id': '4f1c',
      'tur': 'yeni_ihale',
      'metin': 'Cerrahi Malzeme alanında yeni ihale: Eldiven Alımı',
      'okundu': false,
      'olusturuldu': '2027-01-04T11:30:00+00:00',
    };

    test('bütün alanları doğru sütundan okur', () {
      final bildirim = Bildirim.fromJson(satir);
      expect(bildirim.id, 'b1');
      expect(bildirim.ihaleId, '4f1c');
      expect(bildirim.tur, BildirimTuru.yeniIhale);
      expect(bildirim.metin, satir['metin']);
      expect(bildirim.okundu, isFalse);
      expect(bildirim.olusturuldu.toUtc(), DateTime.utc(2027, 1, 4, 11, 30));
    });

    test('hesap bildiriminin ihalesi yoktur', () {
      final bildirim = Bildirim.fromJson({
        ...satir,
        'ihale_id': null,
        'tur': 'hesap',
      });
      expect(bildirim.ihaleId, isNull);
      expect(bildirim.tur, BildirimTuru.hesap);
    });

    test('tanımadığı tür listeyi bozmaz', () {
      final bildirim = Bildirim.fromJson({...satir, 'tur': 'duyuru'});
      expect(bildirim.tur, BildirimTuru.diger);
      expect(bildirim.metin, satir['metin']);
    });

    test('okunmus yalnızca okundu alanını değiştirir', () {
      final once = Bildirim.fromJson(satir);
      final sonra = once.okunmus();
      expect(sonra.okundu, isTrue);
      expect(
        (sonra.id, sonra.ihaleId, sonra.tur, sonra.metin, sonra.olusturuldu),
        (once.id, once.ihaleId, once.tur, once.metin, once.olusturuldu),
      );
    });
  });

  group('IhaleSorusu.fromJson', () {
    const satir = {
      'id': 's1',
      'soru': 'Teslimat tek seferde mi?',
      'yanit': 'Evet, tek seferde.',
      'soruldu': '2027-01-04T11:30:00+00:00',
      'yanitlandi': '2027-01-05T08:00:00+00:00',
      'benim': true,
    };

    test('bütün alanları doğru sütundan okur', () {
      final soru = IhaleSorusu.fromJson(satir);
      expect(soru.id, 's1');
      expect(soru.soru, 'Teslimat tek seferde mi?');
      expect(soru.yanit, 'Evet, tek seferde.');
      expect(soru.soruldu.toUtc(), DateTime.utc(2027, 1, 4, 11, 30));
      expect(soru.yanitlandi!.toUtc(), DateTime.utc(2027, 1, 5, 8));
      expect(soru.benim, isTrue);
    });

    test('yanıtlanmamış sorunun yanıtı ve zamanı boştur', () {
      final soru = IhaleSorusu.fromJson({
        ...satir,
        'yanit': null,
        'yanitlandi': null,
      });
      expect((soru.yanit, soru.yanitlandi), (null, null));
    });
  });

  test('ana sayfa özeti sayıları alan adıyla verir', () {
    final ozet = AnaSayfaOzeti.fromJson({'acik_ihale': 3, 'yakinda': 0});
    expect(ozet.alanlar, {'acik_ihale', 'yakinda'});
    expect((ozet['acik_ihale'], ozet['yakinda']), (3, 0));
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
