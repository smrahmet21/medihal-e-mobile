@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/bildirim_tercihi.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/repositories/profil_repository.dart';
import 'package:medihale_mobil/services/auth_service.dart';
import 'package:supabase/supabase.dart';

import 'ortak.dart';

/// Profil ve ayar ekranlarının sorguları uygulamanın kendi koduyla denenir.
/// Değişiklik yapan testler örnek hesapları değil, kendi açtıkları geçici hesabı kullanır.
void main() {
  ortamiHazirla();

  Matcher kuralHatasi(String mesaj) =>
      isA<KuralHatasi>().having((h) => h.mesaj, 'mesaj', mesaj);

  Future<(ProfilRepository, GeciciHesap)> ac(String rol) async {
    final hesap = await hesapAc(rol, durum: 'onayli');
    return (ProfilRepository(hesap.istemci), hesap);
  }

  group('Profil', () {
    test('F05 kurum kendi bilgilerini görür ve değiştirir', () async {
      final (profiller, hesap) = await ac('kurum');
      final once = await profiller.ayrintilar(hesap.id);
      expect(once.profil.eposta, hesap.eposta);
      expect(once.kurum!.sehirAdi, 'İstanbul');
      expect((once.kurum!.adres, once.kurum!.tanitim), ('', ''));
      expect(once.firma, isNull);

      await profiller.profilKaydet(
        hesap.id,
        adSoyad: 'Ayşe Yılmaz',
        telefon: '+90 312 000 00 00',
      );
      await profiller.kurumKaydet(
        once.kurum!.id,
        sehirId: 6,
        adres: 'Yeni adres',
        tanitim: 'Yeni tanıtım',
      );

      final sonra = await profiller.ayrintilar(hesap.id);
      expect(sonra.profil.adSoyad, 'Ayşe Yılmaz');
      expect(sonra.profil.telefon, '+90 312 000 00 00');
      expect((sonra.kurum!.sehirId, sonra.kurum!.sehirAdi), (6, 'Ankara'));
      expect(
        (sonra.kurum!.adres, sonra.kurum!.tanitim),
        ('Yeni adres', 'Yeni tanıtım'),
      );
      expect(sonra.kurum!.ad, once.kurum!.ad);

      await profiller.profilKaydet(
        hesap.id,
        adSoyad: 'Ayşe Yılmaz',
        telefon: null,
      );
      expect((await profiller.ayrintilar(hesap.id)).profil.telefon, isNull);
    });

    test('F05 firma kendi bilgilerini görür ve değiştirir', () async {
      final (profiller, hesap) = await ac('firma');
      final once = await profiller.ayrintilar(hesap.id);
      expect(once.kurum, isNull);
      expect(once.firma!.urunSayisi, 0);

      await profiller.firmaKaydet(
        once.firma!.id,
        sehirId: 35,
        tanitim: 'Yeni tanıtım',
      );
      final sonra = (await profiller.ayrintilar(hesap.id)).firma!;
      expect((sonra.sehirAdi, sonra.tanitim), ('İzmir', 'Yeni tanıtım'));
    });

    test('F05 denetçinin kuruluşu yoktur', () async {
      final istemci = await giris(Hesap.denetci);
      final (:profil, :kurum, :firma) = await ProfilRepository(istemci)
          .ayrintilar(istemci.auth.currentUser!.id);
      expect(profil.rol, Rol.denetci);
      expect(kurum, isNull);
      expect(firma, isNull);
    });

    test('sınırları formla aynı mesajla veritabanı da uygular', () async {
      final (profiller, hesap) = await ac('kurum');
      final kurum = (await profiller.ayrintilar(hesap.id)).kurum!;
      Future<void> kurumYaz({String adres = '', String tanitim = ''}) =>
          profiller.kurumKaydet(
            kurum.id,
            sehirId: kurum.sehirId,
            adres: adres,
            tanitim: tanitim,
          );

      await expectLater(
        profiller.profilKaydet(hesap.id, adSoyad: 'A', telefon: null),
        throwsA(kuralHatasi('Ad soyad 2 ile 120 karakter arasında olmalı.')),
      );
      for (final telefon in ['', '123456789', '1' * 21, '0312-000-00-00']) {
        await expectLater(
          profiller.profilKaydet(
            hesap.id,
            adSoyad: 'Ayşe Yılmaz',
            telefon: telefon,
          ),
          throwsA(
            kuralHatasi(
              'Telefon 10 ile 20 karakter arasında olmalı; rakam, boşluk ve + içerebilir.',
            ),
          ),
          reason: telefon,
        );
      }
      await expectLater(
        kurumYaz(adres: 'a' * 301),
        throwsA(kuralHatasi('Adres en çok 300 karakter olabilir.')),
      );
      await expectLater(
        kurumYaz(tanitim: 'a' * 1001),
        throwsA(kuralHatasi('Tanıtım en çok 1000 karakter olabilir.')),
      );
      await kurumYaz(adres: 'a' * 300, tanitim: 'a' * 1000);
    });

    test('başkasının profili, kuruluşu ve tercihi değiştirilemez', () async {
      final (_, kurban) = await ac('firma');
      final (_, kurbanKurum) = await ac('kurum');
      final firmaId = await kurban.istemci
          .from('firma')
          .select('id')
          .eq('profil_id', kurban.id)
          .single();
      final kurumId = await kurbanKurum.istemci
          .from('kurum')
          .select('id')
          .eq('profil_id', kurbanKurum.id)
          .single();

      for (final hesap in [Hesap.firma1, Hesap.kurum1, Hesap.yonetici]) {
        final saldirgan = ProfilRepository(await giris(hesap));
        for (final istek in [
          () => saldirgan.profilKaydet(
            kurban.id,
            adSoyad: 'Ele geçirildi',
            telefon: null,
          ),
          () => saldirgan.firmaKaydet(
            firmaId['id'] as String,
            sehirId: 1,
            tanitim: 'Ele geçirildi',
          ),
          () => saldirgan.kurumKaydet(
            kurumId['id'] as String,
            sehirId: 1,
            adres: '',
            tanitim: 'Ele geçirildi',
          ),
          () => saldirgan.tercihKaydet(kurban.id, TercihTuru.soru, acik: false),
        ]) {
          await expectLater(
            istek(),
            throwsA(isA<YetkiHatasi>()),
            reason: hesap.name,
          );
        }
      }
      final sonra = await ProfilRepository(kurban.istemci)
          .ayrintilar(kurban.id);
      expect(sonra.profil.adSoyad, 'Deneme Kişisi');
      expect(sonra.firma!.tanitim, '');
    });

    for (final (tablo, rol) in [('kurum', 'kurum'), ('firma', 'firma')]) {
      test('G21 $rol kendi kuruluş adını değiştiremez', () async {
        final (_, hesap) = await ac(rol);
        await yetkisiz(
          hesap.istemci
              .from(tablo)
              .update({'ad': 'Başka Kuruluş'})
              .eq('profil_id', hesap.id),
        );
      });
    }
  });

  test(
    'F19 tercihler açık başlar, yalnızca değiştirilen tür kapanır',
    () async {
      final (profiller, hesap) = await ac('firma');
      for (final tur in TercihTuru.values) {
        expect((await profiller.tercih(hesap.id)).acikMi(tur), isTrue);
      }
      for (final tur in TercihTuru.values) {
        await profiller.tercihKaydet(hesap.id, tur, acik: false);
        final tercih = await profiller.tercih(hesap.id);
        expect(
          [
            for (final t in TercihTuru.values)
              if (!tercih.acikMi(t)) t,
          ],
          [tur],
        );
        await profiller.tercihKaydet(hesap.id, tur, acik: true);
      }
    },
  );

  group('Şifre', () {
    const yeniSifre = 'yeni-deneme-sifresi';

    Future<void> girisDene(String eposta, String sifre) =>
        AuthService(oturumsuz().auth).girisYap(eposta: eposta, sifre: sifre);

    test('F04 yanlış şu anki şifreyle değişmez', () async {
      final (_, hesap) = await ac('firma');
      await expectLater(
        AuthService(hesap.istemci.auth)
            .sifreDegistir(simdiki: 'yanlis-sifre', yeni: yeniSifre),
        throwsA(kuralHatasi('Şu anki şifreniz yanlış.')),
      );
      expect(hesap.istemci.auth.currentUser!.id, hesap.id);
      await girisDene(hesap.eposta, ornekSifre);
      await expectLater(
        girisDene(hesap.eposta, yeniSifre),
        throwsA(kuralHatasi('E-posta veya şifre yanlış.')),
      );
    });

    test('F04 değişince eskisiyle girilemez, bu oturum sürer, diğeri kapanır', () async {
      final (profiller, hesap) = await ac('firma');
      final digerTelefon = oturumsuz();
      await digerTelefon.auth.signInWithPassword(
        email: hesap.eposta,
        password: ornekSifre,
      );

      final servisi = AuthService(hesap.istemci.auth);
      final kimlikler = <String?>[];
      final abonelik = servisi.oturumDegisimi.listen(
        (_) => kimlikler.add(servisi.kullaniciId),
      );
      addTearDown(abonelik.cancel);
      await servisi.sifreDegistir(simdiki: ornekSifre, yeni: yeniSifre);
      await pumpEventQueue();

      // Kimlik hiç boşalmadığı için uygulama kullanıcıyı giriş ekranına atmaz.
      expect(kimlikler, isNotEmpty);
      expect(kimlikler.toSet(), {hesap.id});
      expect((await profiller.ayrintilar(hesap.id)).profil.id, hesap.id);

      await expectLater(
        girisDene(hesap.eposta, ornekSifre),
        throwsA(kuralHatasi('E-posta veya şifre yanlış.')),
      );
      await girisDene(hesap.eposta, yeniSifre);
      await expectLater(
        digerTelefon.auth.refreshSession(),
        throwsA(isA<AuthException>()),
      );
    });

    test('F04 yeni şifre eskisiyle aynı olamaz', () async {
      final (_, hesap) = await ac('firma');
      await expectLater(
        AuthService(hesap.istemci.auth)
            .sifreDegistir(simdiki: ornekSifre, yeni: ornekSifre),
        throwsA(kuralHatasi('Yeni şifre eskisinden farklı olmalı.')),
      );
    });
  });
}
