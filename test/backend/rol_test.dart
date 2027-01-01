@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/yetki.dart';
import 'package:medihale_mobil/repositories/kullanici_repository.dart';
import 'package:medihale_mobil/repositories/rol_repository.dart';

import '../destek/dokuman.dart' as dokuman;
import 'ortak.dart';

/// Yetki değiştiren her test, hata olsa bile yetkiyi eski haline getirir. Son test bunu doğrular.
void main() {
  ortamiHazirla();

  late RolRepository yonetici;
  setUpAll(() async {
    yonetici = RolRepository(await giris(Hesap.yonetici));
  });

  /// Testten sonra yetkiyi [acik] haline getirir ve testin işlem kayıtlarını siler.
  void geriAl(Rol rol, String yetki, {required bool acik}) {
    final satir = {'rol_kodu': rol.name, 'yetki_kodu': yetki};
    final ad = dokuman.yetkiTablosu().singleWhere((y) => y.kod == yetki).ad;
    addTearDown(() async {
      await (acik
          ? servis.from('rol_yetki').upsert(satir)
          : servis.from('rol_yetki').delete().match(satir));
      await servis
          .from('islem_kaydi')
          .delete()
          .like('islem', 'yetki.%')
          .like('aciklama', '${rol.ad} rol%"$ad"%');
    });
  }

  Future<Set<String>> yetkileri(Rol rol) async =>
      (await yonetici.rolYetkileri())[rol]!;

  group('Okuma', () {
    test('F18 yetkilerin adı ve modülü 0006 dosyasıyla aynıdır', () async {
      Map<String, (String, String)> tablo(List<YetkiTanimi> yetkiler) => {
        for (final y in yetkiler) y.kod: (y.ad, y.modul),
      };
      expect(tablo(await yonetici.yetkiler()), tablo(dokuman.yetkiTablosu()));
    });

    test('F18 rollerin yetkileri docs/06 tablosuyla aynıdır', () async {
      expect(await yonetici.rolYetkileri(), dokuman.rolYetkileri());
    });
  });

  group('G22 yetki açma ve kapama', () {
    test('ihale.yaz kaldırılınca kurum ihale açamaz, verilince açar', () async {
      geriAl(Rol.kurum, Yetki.ihaleYaz, acik: true);
      await yonetici.yetkiDegistir(Rol.kurum, Yetki.ihaleYaz, acik: false);
      await yetkisiz(ihaleAc());

      await yonetici.yetkiDegistir(Rol.kurum, Yetki.ihaleYaz, acik: true);
      final ihale = await ihaleAc();
      expect(ihale.id, isNotEmpty);

      final kayitlar = await servis
          .from('islem_kaydi')
          .select('aciklama')
          .like('islem', 'yetki.%')
          .order('zaman', ascending: false)
          .limit(2);
      expect(
        [for (final k in kayitlar) k['aciklama']],
        [
          'Kurum rolüne "İhale açma ve düzenleme" yetkisini verdi.',
          'Kurum rolünden "İhale açma ve düzenleme" yetkisini kaldırdı.',
        ],
      );
    });

    test('ihale.oku kaldırılınca açık oturum da ihaleleri görmez', () async {
      geriAl(Rol.firma, Yetki.ihaleOku, acik: true);
      final firma = await giris(Hesap.firma1);
      expect(await firma.from('ihale_ozeti').select('id'), isNotEmpty);
      await yonetici.yetkiDegistir(Rol.firma, Yetki.ihaleOku, acik: false);
      expect(await firma.from('ihale_ozeti').select('id'), isEmpty);
    });

    test('bir rolün yetkisi değişince diğer roller etkilenmez', () async {
      geriAl(Rol.denetci, Yetki.raporOku, acik: true);
      final once = await yonetici.rolYetkileri();
      await yonetici.yetkiDegistir(Rol.denetci, Yetki.raporOku, acik: false);
      final sonra = await yonetici.rolYetkileri();
      expect(sonra, {
        ...once,
        Rol.denetci: {...once[Rol.denetci]!}..remove(Yetki.raporOku),
      });
    });

    test('yöneticinin iki yetkisi kaldırılamaz', () async {
      for (final kod in [Yetki.rolYonet, Yetki.kullaniciYonet]) {
        await expectLater(
          yonetici.yetkiDegistir(Rol.yonetici, kod, acik: false),
          throwsA(
            kuralHatasi(
              'G22',
              'Bu yetki kaldırılamaz. Kaldırılırsa kimse geri veremez.',
            ),
          ),
        );
      }
      expect(
        await yetkileri(Rol.yonetici),
        containsAll([Yetki.rolYonet, Yetki.kullaniciYonet]),
      );
    });

    test('veritabanı, tablodaki her uygunsuz eşleşmeyi reddeder', () async {
      final once = await yonetici.rolYetkileri();
      for (final MapEntry(key: kod, value: roller)
          in dokuman.verilebilirRolTablosu().entries) {
        for (final rol in Rol.values) {
          if (roller.contains(rol)) continue;
          await expectLater(
            yonetici.yetkiDegistir(rol, kod, acik: true),
            throwsA(kuralHatasi('G22', 'Bu yetki bu role verilemez.')),
            reason: '${rol.name} $kod',
          );
        }
      }
      expect(await yonetici.rolYetkileri(), once);
    });

    test('veritabanı, tablodaki her uygun eşleşmeyi kabul eder', () async {
      // Zaten açık olan yetkiyi yeniden vermek bir şey değiştirmez ve kayıt yazmaz.
      final once = await servis.from('islem_kaydi').count();
      for (final MapEntry(key: kod, value: roller)
          in dokuman.verilebilirRolTablosu().entries) {
        for (final rol in roller) {
          await yonetici.yetkiDegistir(rol, kod, acik: true);
        }
      }
      expect(await yonetici.rolYetkileri(), dokuman.rolYetkileri());
      expect(await servis.from('islem_kaydi').count(), once);
    });

    test('bilinmeyen yetki reddedilir', () async {
      await expectLater(
        yonetici.yetkiDegistir(Rol.kurum, 'yok.boyle', acik: true),
        throwsA(kuralHatasi('G22', 'Rol veya yetki bulunamadı.')),
      );
    });

    for (final hesap in Hesap.values.where((h) => h.name.endsWith('1'))) {
      test('${hesap.name} yetki veremez', () async {
        await expectLater(
          RolRepository(await giris(hesap))
              .yetkiDegistir(Rol.firma, Yetki.takipYaz, acik: false),
          throwsA(yetkiHatasi),
        );
      });
    }

    test('rol_yetki tablosuna yönetici de doğrudan yazamaz', () async {
      final istemci = await giris(Hesap.yonetici);
      await yetkisiz(
        istemci.from('rol_yetki').insert({
          'rol_kodu': 'yonetici',
          'yetki_kodu': Yetki.teklifIncele,
        }),
      );
      await yetkisiz(
        istemci.from('rol_yetki').delete().eq('rol_kodu', 'denetci'),
      );
      await yetkisiz(
        istemci
            .from('rol_yetki')
            .update({'rol_kodu': 'firma'})
            .eq('rol_kodu', 'kurum'),
      );
      expect(await yonetici.rolYetkileri(), dokuman.rolYetkileri());
    });
  });

  group('G21 yönetici ataması', () {
    Future<Rol> rolu(String id) async =>
        (await KullaniciRepository(await giris(Hesap.yonetici)).kullanici(id))
            .rol;

    test(
      'denetçi yönetici yapılır, yetkisi hemen değişir, geri alınır',
      () async {
        final hesap = await hesapAc('denetci', durum: 'onayli');
        addTearDown(
          () => servis
              .from('islem_kaydi')
              .delete()
              .eq('islem', 'rol.degistir')
              .like('aciklama', 'Deneme Kişisi%'),
        );
        await yonetici.rolDegistir(hesap.id, Rol.yonetici);
        expect(await rolu(hesap.id), Rol.yonetici);
        // Açık oturumu hesapları görür, teklif yetkisi kalkar.
        expect(
          (await hesap.istemci.from('profil').select('id')).length,
          greaterThan(1),
        );

        await yonetici.rolDegistir(hesap.id, Rol.denetci);
        expect(await rolu(hesap.id), Rol.denetci);
        expect(await hesap.istemci.from('profil').select('id'), hasLength(1));
      },
    );

    test('kurum ve firma yönetici veya denetçi yapılamaz', () async {
      for (final rol in ['kurum', 'firma']) {
        final hesap = await hesapAc(rol, durum: 'onayli');
        for (final yeni in [Rol.yonetici, Rol.denetci]) {
          await expectLater(
            yonetici.rolDegistir(hesap.id, yeni),
            throwsA(kuralHatasi('G21')),
          );
        }
        expect(await rolu(hesap.id), Rol.koddan(rol));
      }
    });

    test('denetçi kurum veya firma yapılamaz', () async {
      final hesap = await hesapAc('denetci', durum: 'onayli');
      for (final yeni in [Rol.kurum, Rol.firma]) {
        await expectLater(
          yonetici.rolDegistir(hesap.id, yeni),
          throwsA(kuralHatasi('G21')),
        );
      }
    });

    test('yönetici kendi rolünü değiştiremez', () async {
      final kimlik = (await giris(Hesap.yonetici)).auth.currentUser!.id;
      await expectLater(
        yonetici.rolDegistir(kimlik, Rol.denetci),
        throwsA(kuralHatasi('G21', 'Kendi rolünüzü değiştiremezsiniz.')),
      );
    });

    test('firma atama fonksiyonunu elle çağırınca reddedilir', () async {
      final denetci = (await giris(Hesap.denetci)).auth.currentUser!.id;
      await expectLater(
        RolRepository(await giris(Hesap.firma1))
            .rolDegistir(denetci, Rol.yonetici),
        throwsA(yetkiHatasi),
      );
    });
  });

  test('G25 yetki tabloya elle yazılsa da yönetici teklif göremez', () async {
    final ihale = await ihaleAc();
    final teklifId = await teklifVer(Hesap.firma1, ihale, 4850);
    await kapat(ihale);
    geriAl(Rol.yonetici, Yetki.teklifIncele, acik: false);
    await servis.from('rol_yetki').insert({
      'rol_kodu': 'yonetici',
      'yetki_kodu': Yetki.teklifIncele,
    });

    final istemci = await giris(Hesap.yonetici);
    for (final tablo in ['teklif', 'teklif_ozeti']) {
      expect(
        await istemci.from(tablo).select('id').eq('id', teklifId),
        isEmpty,
        reason: tablo,
      );
    }
  });

  test('testler arkasında yetki değişikliği bırakmaz', () async {
    expect(await yonetici.rolYetkileri(), dokuman.rolYetkileri());
  });
}
