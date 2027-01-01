import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/oturum.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/providers/oturum_provider.dart';

import '../destek/sahte.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Sahte sahte;
  late ProviderContainer kap;
  setUp(() {
    sahte = Sahte();
    kap = ProviderContainer.test(
      overrides: sahte.overrides,
      retry: (sayi, hata) => null,
    );
  });

  OturumNotifier oturum() => kap.read(oturumProvider.notifier);

  Future<void> girisYap(String eposta) =>
      oturum().girisYap(eposta: eposta, sifre: 'deneme şifresi');

  test('kayıtlı oturum yoksa profil okunmaz', () async {
    expect(await kap.read(oturumProvider.future), isA<OturumYok>());
    expect(sahte.profil.okunma, 0);
  });

  test('onaylı hesap rolü ve yetkileriyle açılır', () async {
    sahte
      ..auth.kullaniciId = 'a'
      ..hesap(Rol.firma, yetkiler: {'teklif.ver'});
    final acik = await kap.read(oturumProvider.future) as OturumAcik;
    expect(acik.rol, Rol.firma);
    expect(kap.read(yetkilerProvider), {'teklif.ver'});
  });

  for (final durum in [HesapDurumu.beklemede, HesapDurumu.askida]) {
    test('G20 ${durum.name} hesabın yetkisi yoktur', () async {
      sahte
        ..auth.kullaniciId = 'a'
        ..hesap(Rol.firma, durum: durum, not: 'Belge eksik.');
      final bekleyen = await kap.read(oturumProvider.future) as OturumBekliyor;
      expect((bekleyen.durum, bekleyen.not), (durum, 'Belge eksik.'));
      expect(kap.read(yetkilerProvider), isEmpty);
    });
  }

  test('profil okunamazsa oturum kapanmaz, yenileyince açılır', () async {
    sahte
      ..auth.kullaniciId = 'a'
      ..hesap(Rol.kurum)
      ..profil.hata = const BaglantiHatasi();
    await expectLater(
      kap.read(oturumProvider.future),
      throwsA(isA<BaglantiHatasi>()),
    );
    expect(sahte.auth.kullaniciId, 'a');

    sahte.profil.hata = null;
    await oturum().yenile();
    expect(kap.read(oturumProvider).value, isA<OturumAcik>());
  });

  test(
    'yenileme başarısız olursa önceki oturum kullanılmaya devam eder',
    () async {
      sahte
        ..auth.kullaniciId = 'a'
        ..hesap(Rol.kurum);
      await kap.read(oturumProvider.future);

      sahte.profil.hata = const BaglantiHatasi();
      await expectLater(oturum().yenile(), throwsA(isA<BaglantiHatasi>()));
      expect(kap.read(oturumProvider).hasError, isTrue);
      expect(kap.read(oturumProvider).value, isA<OturumAcik>());
    },
  );

  test(
    'hesap değişince kullanıcıya ait sağlayıcılar kendiliğinden yenilenir',
    () async {
      // Modüllerin liste sağlayıcıları da böyle yazılır: kimliği izler.
      final kisiselListe = FutureProvider(
        (ref) async => '${ref.watch(kullaniciKimligiProvider)} listesi',
      );
      sahte.hesap(Rol.firma);

      await girisYap('firma1');
      expect(await kap.read(kisiselListe.future), 'firma1 listesi');

      await oturum().cikisYap();
      expect(kap.read(oturumProvider).value, isA<OturumYok>());
      expect(kap.read(yetkilerProvider), isEmpty);
      expect(await kap.read(kisiselListe.future), 'null listesi');

      await girisYap('firma2');
      expect(await kap.read(kisiselListe.future), 'firma2 listesi');
    },
  );
}
