@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/repositories/katalog_repository.dart';
import 'package:medihale_mobil/repositories/profil_repository.dart';
import 'package:medihale_mobil/services/auth_service.dart';
import 'package:supabase/supabase.dart';

import '../destek/dokuman.dart';
import 'ortak.dart';

/// Uygulamanın kendi servis ve repository kodu, gerçek sunucunun yanıtlarıyla denenir.
/// Widget testlerinde bunların yerinde sahteleri durur, yanlış okunan bir alanı onlar göstermez.
void main() {
  ortamiHazirla();

  Matcher kuralHatasi(String mesaj) =>
      isA<KuralHatasi>().having((h) => h.mesaj, 'mesaj', mesaj);

  group('Giriş', () {
    test('F02 doğru şifre oturum açar, çıkış kapatır', () async {
      final servisi = AuthService(oturumsuz().auth);
      final olaylar = <String?>[];
      final abonelik = servisi.oturumDegisimi.listen(
        (_) => olaylar.add(servisi.kullaniciId),
      );
      addTearDown(abonelik.cancel);
      expect(servisi.kullaniciId, isNull);

      await servisi.girisYap(eposta: Hesap.kurum1.eposta, sifre: ornekSifre);
      final kimlik = servisi.kullaniciId;
      expect(kimlik, isNotNull);

      await servisi.cikisYap();
      expect(servisi.kullaniciId, isNull);
      await pumpEventQueue();
      expect(olaylar, isNotEmpty);
      expect(olaylar.last, isNull);
    });

    test('F02 yanlış şifre ve olmayan hesap aynı mesajı verir', () async {
      for (final eposta in [Hesap.kurum1.eposta, geciciEposta()]) {
        final servisi = AuthService(oturumsuz().auth);
        await expectLater(
          servisi.girisYap(eposta: eposta, sifre: 'yanlis-sifre'),
          throwsA(kuralHatasi('E-posta veya şifre yanlış.')),
          reason: eposta,
        );
        expect(servisi.kullaniciId, isNull);
      }
    });
  });

  group('Kayıt', () {
    const sifre = 'deneme-sifresi';
    const kayitMesaji =
        'Kayıt tamamlanamadı. Bu e-posta veya vergi numarasıyla bir hesap olabilir.';

    KurulusBilgisi kurulus() {
      final bilgi = kayitBilgisi('firma');
      return (
        ad: bilgi['kurulus_adi'] as String,
        vergiNo: bilgi['vergi_no'] as String,
        sehirId: bilgi['sehir_id'] as int,
      );
    }

    /// Uygulamanın koduyla hesap açar, test bitince siler.
    Future<SupabaseClient> kayitOl(
      Rol rol, {
      String? eposta,
      KurulusBilgisi? kurulus,
    }) async {
      final istemci = oturumsuz();
      await AuthService(istemci.auth).kayitOl(
        rol: rol,
        adSoyad: 'Deneme Kişisi',
        eposta: eposta ?? geciciEposta(),
        sifre: sifre,
        kurulus: kurulus,
      );
      final id = istemci.auth.currentUser!.id;
      addTearDown(() => hesapSil(id));
      return istemci;
    }

    test('F01 G20 firma kaydı oturum açar, hesap beklemede okunur', () async {
      final bilgi = kurulus();
      final istemci = await kayitOl(Rol.firma, kurulus: bilgi);
      final (:profil, yetkiler: _, :kurulusId) = await ProfilRepository(istemci)
          .kendim(istemci.auth.currentUser!.id);

      expect(profil.rol, Rol.firma);
      expect(profil.durum, HesapDurumu.beklemede);
      expect(profil.adSoyad, 'Deneme Kişisi');
      expect(profil.vergiNo, bilgi.vergiNo);
      expect(profil.telefon, isNull);
      expect(profil.durumNotu, isNull);

      final firma = await servis
          .from('firma')
          .select('id, ad, sehir_id')
          .eq('profil_id', profil.id)
          .single();
      expect(firma, {
        'id': kurulusId,
        'ad': bilgi.ad,
        'sehir_id': bilgi.sehirId,
      });
    });

    test('F01 denetçi kuruluş bilgisi olmadan kayıt olur', () async {
      final istemci = await kayitOl(Rol.denetci);
      final (:profil, yetkiler: _, :kurulusId) = await ProfilRepository(istemci)
          .kendim(istemci.auth.currentUser!.id);
      expect(profil.rol, Rol.denetci);
      expect(profil.vergiNo, isNull);
      expect(kurulusId, isNull);
    });

    test('F01 kullanılmış e-posta veya vergi numarası reddedilir', () async {
      final bilgi = kurulus();
      final eposta = geciciEposta();
      await kayitOl(Rol.firma, eposta: eposta, kurulus: bilgi);

      await expectLater(
        kayitOl(Rol.firma, eposta: eposta, kurulus: kurulus()),
        throwsA(kuralHatasi(kayitMesaji)),
        reason: 'aynı e-posta',
      );
      await expectLater(
        kayitOl(Rol.firma, kurulus: bilgi),
        throwsA(kuralHatasi(kayitMesaji)),
        reason: 'aynı vergi numarası',
      );
    });

    test('G21 uygulamanın koduyla da yönetici hesabı açılamaz', () async {
      await expectLater(
        kayitOl(Rol.yonetici),
        throwsA(kuralHatasi(kayitMesaji)),
      );
    });
  });

  group('Kendi profili', () {
    for (final (hesap, rol) in const [
      (Hesap.yonetici, Rol.yonetici),
      (Hesap.kurum1, Rol.kurum),
      (Hesap.firma1, Rol.firma),
      (Hesap.denetci, Rol.denetci),
    ]) {
      test('G22 ${rol.ad} yetkileri docs/06 tablosuyla aynıdır', () async {
        final istemci = await giris(hesap);
        final (:profil, :yetkiler, :kurulusId) = await ProfilRepository(istemci)
            .kendim(istemci.auth.currentUser!.id);
        expect(profil.rol, rol);
        expect(profil.durum, HesapDurumu.onayli);
        expect(profil.eposta, hesap.eposta);
        expect(yetkiler, rolYetkileri()[rol]);
        expect(
          kurulusId,
          rol == Rol.kurum || rol == Rol.firma ? isNotNull : isNull,
        );
      });
    }
  });

  test(
    'kayıt formundaki 81 şehir girişsiz ve alfabe sırasında gelir',
    () async {
      final sehirler = await KatalogRepository(oturumsuz()).sehirler();
      final adlar = [for (final sehir in sehirler) sehir.ad];
      expect(adlar, hasLength(81));
      expect(adlar.first, 'Adana');
      expect(adlar.last, 'Zonguldak');
      for (final (once, sonra) in const [
        ('Bursa', 'Çanakkale'),
        ('Isparta', 'İstanbul'),
        ('Kırşehir', 'Kilis'),
        ('Sivas', 'Şanlıurfa'),
        ('Uşak', 'Van'),
      ]) {
        expect(
          adlar.indexOf(once),
          lessThan(adlar.indexOf(sonra)),
          reason: once,
        );
      }
      expect(sehirler.singleWhere((s) => s.ad == 'İstanbul').id, 34);
    },
  );

  test('sunucuya ulaşılamayınca bağlantı hatası verir', () async {
    // 9 numaralı kapıyı hiçbir program dinlemez, istek hemen geri döner.
    final istemci = SupabaseClient(
      'http://127.0.0.1:9',
      'anahtar',
      postgrestOptions: const PostgrestClientOptions(retryEnabled: false),
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    addTearDown(istemci.dispose);

    for (final istek in [
      () =>
          AuthService(istemci.auth)
              .girisYap(eposta: 'a@b.test', sifre: 'sifre'),
      () => KatalogRepository(istemci).sehirler(),
      () => ProfilRepository(istemci).kendim('kimlik'),
    ]) {
      await expectLater(istek(), throwsA(isA<BaglantiHatasi>()));
    }
  });
}
