import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/kullanici.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/yetki.dart';

import '../destek/dokuman.dart';

void main() {
  const satir = {
    'id': '4f1c',
    'rol_kodu': 'kurum',
    'ad_soyad': 'Ayşe Yılmaz',
    'eposta': 'ayse@ornek.test',
    'telefon': '0312 000 00 00',
    'vergi_no': '1234567890',
    'durum': 'askida',
    'durum_notu': 'Belge eksik.',
    'olusturuldu': '2027-01-04T09:30:00+00:00',
    'kurum': {
      'ad': 'Şehir Hastanesi',
      'sehir': {'ad': 'Ankara'},
    },
    'firma': null,
  };

  group('Kullanici.fromJson', () {
    test('bütün alanları doğru sütundan okur', () {
      final kullanici = Kullanici.fromJson(satir);
      expect(kullanici.id, '4f1c');
      expect(kullanici.rol, Rol.kurum);
      expect(kullanici.adSoyad, 'Ayşe Yılmaz');
      expect(kullanici.eposta, 'ayse@ornek.test');
      expect(kullanici.telefon, '0312 000 00 00');
      expect(kullanici.vergiNo, '1234567890');
      expect(kullanici.durum, HesapDurumu.askida);
      expect(kullanici.durumNotu, 'Belge eksik.');
      expect(kullanici.kurulusAdi, 'Şehir Hastanesi');
      expect(kullanici.sehirAdi, 'Ankara');
      expect(kullanici.olusturuldu, DateTime.utc(2027, 1, 4, 9, 30).toLocal());
      expect(kullanici.gorunenAd, 'Şehir Hastanesi');
    });

    test('firmanın adı firma ilişkisinden gelir', () {
      final kullanici = Kullanici.fromJson({
        ...satir,
        'rol_kodu': 'firma',
        'kurum': null,
        'firma': {
          'ad': 'Işık Medikal',
          'sehir': {'ad': 'İzmir'},
        },
      });
      expect(kullanici.kurulusAdi, 'Işık Medikal');
      expect(kullanici.sehirAdi, 'İzmir');
    });

    test('kuruluşu olmayan denetçi adıyla görünür', () {
      final kullanici = Kullanici.fromJson({
        ...satir,
        'rol_kodu': 'denetci',
        'vergi_no': null,
        'telefon': null,
        'durum_notu': null,
        'kurum': null,
      });
      expect(kullanici.kurulusAdi, isNull);
      expect(kullanici.sehirAdi, isNull);
      expect(kullanici.gorunenAd, 'Ayşe Yılmaz');
    });
  });

  group('hesap araması', () {
    Kullanici hesap(String id, String rol, String ad, String? kurulus) =>
        Kullanici.fromJson({
          ...satir,
          'id': id,
          'rol_kodu': rol,
          'ad_soyad': ad,
          'eposta': '$id@ornek.test',
          'kurum': kurulus == null
              ? null
              : {
                  'ad': kurulus,
                  'sehir': {'ad': 'Ankara'},
                },
        });
    final hesaplar = [
      hesap('bir', 'kurum', 'İrem Şahin', 'Şehir Hastanesi'),
      hesap('iki', 'firma', 'Işıl Kaya', 'Çelik Medikal'),
      hesap('uc', 'denetci', 'Ömer Öz', null),
    ];
    List<String> bul({String arama = '', Rol? rol}) => [
      for (final h in hesaplar.suz(arama: arama, rol: rol)) h.id,
    ];

    test('süzgeç boşsa hepsi kalır', () {
      expect(bul(), ['bir', 'iki', 'uc']);
      expect(bul(arama: '   '), ['bir', 'iki', 'uc']);
    });

    test('ad, kuruluş ve e-postada Türkçe harfe duyarlı arar', () {
      expect(bul(arama: 'İREM'), ['bir']);
      expect(bul(arama: 'IŞIL'), ['iki']);
      expect(bul(arama: 'çelik'), ['iki']);
      expect(bul(arama: 'ÖMER'), ['uc']);
      expect(bul(arama: 'uc@'), ['uc']);
      expect(bul(arama: 'yok'), isEmpty);
    });

    test('rol süzgeci aramayla birlikte uygulanır', () {
      expect(bul(rol: Rol.firma), ['iki']);
      expect(bul(rol: Rol.kurum, arama: 'medikal'), isEmpty);
    });
  });

  group('G22 yetki ve rol eşleşmesi', () {
    test('docs/modules/role-management tablosuyla aynıdır', () {
      expect(verilebilirRolTablosu(), hasLength(15));
      expect(verilebilirRoller, verilebilirRolTablosu());
    });

    test('rollerin başlangıç yetkilerinin hepsi verilebilir', () {
      rolYetkileri().forEach((rol, kodlar) {
        for (final kod in kodlar) {
          expect(verilebilirRoller[kod], contains(rol), reason: '$rol $kod');
        }
      });
    });

    test('yalnızca yöneticinin iki yetkisi kilitlidir', () {
      final kilitliler = {
        for (final rol in Rol.values)
          for (final kod in verilebilirRoller.keys)
            if (kilitliMi(rol, kod)) (rol, kod),
      };
      expect(kilitliler, {
        (Rol.yonetici, Yetki.rolYonet),
        (Rol.yonetici, Yetki.kullaniciYonet),
      });
    });

    test('yetkiler modüllere docs/06 sırasıyla dağılır', () {
      // Veritabanı sırası belli değildir.
      final tablo = yetkiTablosu().reversed;
      expect(moduleGore(tablo, Rol.kurum).keys, [
        'İhale',
        'Soru',
        'Teklif',
        'Firma ve ürün',
      ]);
      expect(
        [for (final y in moduleGore(tablo, Rol.kurum)['Teklif']!) y.kod],
        [Yetki.teklifIncele, Yetki.kazananSec],
      );
      for (final rol in Rol.values) {
        final gorunen = {
          for (final grup in moduleGore(tablo, rol).values)
            for (final yetki in grup) yetki.kod,
        };
        expect(gorunen, {
          for (final MapEntry(key: kod, value: roller)
              in verilebilirRolTablosu().entries)
            if (roller.contains(rol)) kod,
        });
      }
    });
  });
}
