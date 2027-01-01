import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/router.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/oturum.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/widgets/uygulama_iskeleti.dart';

import '../destek/dokuman.dart' as dokuman;

/// Beklenen değerler dokümandan okunur, böylece kod ile doküman birbirinden ayrılamaz.
void main() {
  final ekranListesi = dokuman.ekranListesi();
  final rolYetkileri = dokuman.rolYetkileri();
  const rolSirasi = [Rol.yonetici, Rol.kurum, Rol.firma, Rol.denetci];

  OturumAcik oturum(Rol rol) => OturumAcik(rol, rolYetkileri[rol]!);
  String somut(String kalip) => kalip.replaceAll(':id', '4f1c-77');

  test('dokümanlar beklenen biçimde okundu', () {
    expect({for (final e in ekranListesi) e.no}, hasLength(30));
    expect(ekranListesi, hasLength(32), reason: 'E16 ve E20 iki adreslidir');
    expect(rolYetkileri[Rol.yonetici], hasLength(7));
    expect(rolYetkileri[Rol.kurum], hasLength(6));
    expect(rolYetkileri[Rol.firma], hasLength(6));
    expect(rolYetkileri[Rol.denetci], hasLength(5));
  });

  test('30 ekranın adresi docs/05 ile aynıdır', () {
    expect(ekranlar.keys.toSet(), {for (final e in ekranListesi) e.adres});
  });

  test('onaylı hesabın açabileceği her adresin yetkisi tabloda yazar', () {
    const oturumsuzAdresler = {'/giris', '/kayit', '/hesap-durumu'};
    expect(
      adresYetkileri.keys.toSet(),
      ekranlar.keys.toSet().difference(oturumsuzAdresler),
    );
  });

  group('giriş yapmamış kullanıcı', () {
    test('giriş ve kaydı açar', () {
      expect(yonlendir(const OturumYok(), '/giris'), isNull);
      expect(yonlendir(const OturumYok(), '/kayit'), isNull);
    });

    test('diğer bütün adreslerden girişe gönderilir', () {
      for (final adres in {...adresYetkileri.keys, '/hesap-durumu', '/'}) {
        expect(
          yonlendir(const OturumYok(), somut(adres)),
          '/giris',
          reason: adres,
        );
      }
    });
  });

  for (final durum in [HesapDurumu.beklemede, HesapDurumu.askida]) {
    test('G20 ${durum.name} hesap yalnızca Hesap Durumu ekranını açar', () {
      final hesap = OturumBekliyor(durum, null);
      expect(yonlendir(hesap, '/hesap-durumu'), isNull);
      for (final adres in {...adresYetkileri.keys, '/giris', '/kayit'}) {
        expect(yonlendir(hesap, somut(adres)), '/hesap-durumu', reason: adres);
      }
    });
  }

  for (final rol in rolSirasi) {
    group('${rol.ad} hesabı', () {
      for (final ekran in ekranListesi) {
        final acik = ekran.roller.contains(rol);
        test('${ekran.adres} ${acik ? 'açar' : 'açamaz'}', () {
          expect(
            yonlendir(oturum(rol), somut(ekran.adres)),
            acik ? isNull : '/ana-sayfa',
          );
        });
      }

      test('tanımsız adresten ana sayfaya gönderilir', () {
        for (final adres in ['/', '/yok', '/ihaleler/1/yok', '/ihaleler/']) {
          expect(yonlendir(oturum(rol), adres), '/ana-sayfa', reason: adres);
        }
      });

      test('dört sekmesini de açabilir', () {
        expect(sekmeler[rol], hasLength(4));
        for (final sekme in sekmeler[rol]!) {
          expect(yonlendir(oturum(rol), sekme.adres), isNull, reason: sekme.ad);
        }
      });
    });
  }

  test('G22 yönetici yetkiyi kapatınca adres de kapanır', () {
    final yetkiler = {...rolYetkileri[Rol.firma]!}..remove(Yetki.teklifVer);
    final firma = OturumAcik(Rol.firma, yetkiler);
    expect(yonlendir(firma, '/ihaleler/1/teklif'), '/ana-sayfa');
    expect(yonlendir(firma, '/tekliflerim'), '/ana-sayfa');
    expect(yonlendir(firma, '/ihaleler/1'), isNull);
  });
}
