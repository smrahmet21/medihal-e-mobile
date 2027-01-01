@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/kullanici.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/repositories/kullanici_repository.dart';

import 'ortak.dart';

/// Yöneticinin hesaplarla ilgili işlemleri uygulamanın kendi repository koduyla denenir.
void main() {
  ortamiHazirla();

  late KullaniciRepository yonetici;
  setUpAll(() async {
    yonetici = KullaniciRepository(await giris(Hesap.yonetici));
  });

  /// Geçici hesap açar. Yöneticinin bu hesapla ilgili işlem kayıtlarını da siler.
  Future<GeciciHesap> gecici(String rol, {String durum = 'beklemede'}) async {
    final hesap = await hesapAc(rol, durum: durum);
    final ad = (await yonetici.kullanici(hesap.id)).gorunenAd;
    addTearDown(
      () => servis.from('islem_kaydi').delete().like('aciklama', '$ad hesabı%'),
    );
    return hesap;
  }

  Future<List<String>> kayitlar(GeciciHesap hesap) async {
    final ad = (await yonetici.kullanici(hesap.id)).gorunenAd;
    final satirlar = await servis
        .from('islem_kaydi')
        .select('islem, aciklama')
        .like('aciklama', '$ad hesabı%')
        .order('zaman', ascending: true);
    return [for (final satir in satirlar) satir['islem'] as String];
  }

  group('Liste', () {
    test(
      'F03 yönetici bütün örnek hesapları rolü ve kuruluşuyla görür',
      () async {
        final onayli = await yonetici.kullanicilar(HesapDurumu.onayli);
        final ornekler = {for (final k in onayli) k.eposta: k};
        for (final hesap in Hesap.values) {
          final kullanici = ornekler[hesap.eposta];
          expect(kullanici, isNotNull, reason: hesap.name);
          final kurulusu =
              kullanici!.rol == Rol.kurum || kullanici.rol == Rol.firma;
          expect(kullanici.kurulusAdi != null, kurulusu, reason: hesap.name);
          expect(kullanici.sehirAdi != null, kurulusu, reason: hesap.name);
          expect(kullanici.vergiNo != null, kurulusu, reason: hesap.name);
        }
      },
    );

    test('F03 onay bekleyenler eskiden yeniye gelir, sayısı tutar', () async {
      final ilk = await gecici('kurum');
      final ikinci = await gecici('denetci');
      final liste = await yonetici.kullanicilar(HesapDurumu.beklemede);
      final sira = [for (final k in liste) k.id];
      expect(sira.indexOf(ilk.id), lessThan(sira.indexOf(ikinci.id)));
      expect(sira, contains(ikinci.id));
      expect(await yonetici.sayisi(HesapDurumu.beklemede), liste.length);

      final denetci = liste.singleWhere((k) => k.id == ikinci.id);
      expect((denetci.rol, denetci.kurulusAdi), (Rol.denetci, null));
    });

    test('onaylı hesaplar ada göre gelir, sayfalar çakışmaz', () async {
      final ilkSayfa = await yonetici.kullanicilar(HesapDurumu.onayli);
      final atlanmis = await yonetici.kullanicilar(HesapDurumu.onayli, atla: 3);
      expect(
        [for (final k in atlanmis) k.id],
        [for (final k in ilkSayfa.skip(3)) k.id],
      );
    });

    for (final hesap in [Hesap.kurum1, Hesap.firma1, Hesap.denetci]) {
      test('${hesap.name} listede yalnızca kendini görür', () async {
        final repository = KullaniciRepository(await giris(hesap));
        final liste = await repository.kullanicilar(HesapDurumu.onayli);
        expect([for (final k in liste) k.eposta], [hesap.eposta]);

        final baskasi = (await yonetici.kullanicilar(HesapDurumu.onayli))
            .firstWhere((k) => k.eposta != hesap.eposta);
        await expectLater(
          repository.kullanici(baskasi.id),
          throwsA(
            isA<KuralHatasi>().having(
              (h) => h.mesaj,
              'mesaj',
              'Bu hesap bulunamadı.',
            ),
          ),
        );
      });
    }
  });

  group('G20 durum değiştirme', () {
    test('onay hesabı açar, bildirim ve işlem kaydı oluşur', () async {
      final hesap = await gecici('firma');
      await yonetici.durumDegistir(hesap.id, HesapDurumu.onayli);
      expect((await yonetici.kullanici(hesap.id)).durum, HesapDurumu.onayli);
      expect(await hesap.istemci.from('ihale').select('id'), isNotEmpty);
      expect(await hesap.istemci.from('bildirim').select('tur, metin'), [
        {'tur': 'hesap', 'metin': 'Hesabınız onaylandı.'},
      ]);
      expect(await kayitlar(hesap), ['hesap.onayla']);
    });

    test('reddedilen hesap yöneticinin yazdığı nedeni görür', () async {
      final hesap = await gecici('kurum');
      await yonetici.durumDegistir(
        hesap.id,
        HesapDurumu.askida,
        neden: '  Vergi numarası hatalı. ',
      );
      final satirlar = await hesap.istemci
          .from('profil')
          .select('durum, durum_notu');
      expect(satirlar, [
        {'durum': 'askida', 'durum_notu': 'Vergi numarası hatalı.'},
      ]);
      expect(await kayitlar(hesap), ['hesap.askiya_al']);
    });

    test('askıya alınan kullanıcı açık oturumuyla veri göremez ve işlem '
        'yapamaz', () async {
      final hesap = await gecici('firma', durum: 'onayli');
      final istemci = hesap.istemci;
      expect(await istemci.from('ihale').select('id'), isNotEmpty);

      await yonetici.durumDegistir(
        hesap.id,
        HesapDurumu.askida,
        neden: 'Belge eksik.',
      );
      for (final tablo in ['ihale_ozeti', 'kategori', 'kurum', 'bildirim']) {
        expect(await istemci.from(tablo).select(), isEmpty, reason: tablo);
      }
      final firma = await istemci.from('firma').select('id').single();
      await yetkisiz(
        istemci.from('urun').insert({
          'firma_id': firma['id'],
          'kategori_id': (await urunTuru('Sedye')).kategoriId,
          'ad': 'Askıdaki ürün',
          'aciklama': 'Eklenmemeli.',
        }),
      );
    });

    test('askıdan çıkınca neden silinir, erişim geri gelir', () async {
      final hesap = await gecici('firma', durum: 'onayli');
      await yonetici.durumDegistir(
        hesap.id,
        HesapDurumu.askida,
        neden: 'Belge eksik.',
      );
      await yonetici.durumDegistir(hesap.id, HesapDurumu.onayli);

      final kullanici = await yonetici.kullanici(hesap.id);
      expect(
        (kullanici.durum, kullanici.durumNotu),
        (HesapDurumu.onayli, null),
      );
      expect(await hesap.istemci.from('ihale').select('id'), isNotEmpty);
      expect(await hesap.istemci.from('bildirim').select('metin'), [
        {'metin': 'Hesabınız askıdan çıkarıldı.'},
      ]);
      expect(await kayitlar(hesap), ['hesap.askiya_al', 'hesap.askidan_cikar']);
    });

    test('neden 5 ile 300 karakter arasındadır', () async {
      final hesap = await gecici('kurum');
      for (final neden in [null, '', 'abcd', '  abcd  ', 'a' * 301]) {
        await expectLater(
          yonetici.durumDegistir(hesap.id, HesapDurumu.askida, neden: neden),
          throwsA(kuralHatasi('G20')),
          reason: '$neden',
        );
      }
      expect((await yonetici.kullanici(hesap.id)).durum, HesapDurumu.beklemede);

      for (final neden in ['abcde', '😀' * 300]) {
        await yonetici.durumDegistir(
          hesap.id,
          HesapDurumu.askida,
          neden: neden,
        );
        expect((await yonetici.kullanici(hesap.id)).durumNotu, neden);
        await yonetici.durumDegistir(hesap.id, HesapDurumu.onayli);
      }
    });

    test('iki yönetici aynı hesabı onaylarsa ikincisi uyarılır', () async {
      final hesap = await gecici('kurum');
      await yonetici.durumDegistir(hesap.id, HesapDurumu.onayli);
      await expectLater(
        yonetici.durumDegistir(hesap.id, HesapDurumu.onayli),
        throwsA(
          kuralHatasi(
            'G20',
            'Hesabın durumu zaten değişmiş, listeyi yenileyin.',
          ),
        ),
      );
      expect(await hesap.istemci.from('bildirim').select('id'), hasLength(1));
      expect(await kayitlar(hesap), ['hesap.onayla']);
    });

    test('hesap yeniden beklemeye alınamaz, olmayan hesap söylenir', () async {
      final hesap = await gecici('kurum', durum: 'onayli');
      await expectLater(
        yonetici.durumDegistir(hesap.id, HesapDurumu.beklemede),
        throwsA(kuralHatasi('G20')),
      );
      await expectLater(
        yonetici.durumDegistir(
          '00000000-0000-0000-0000-000000000000',
          HesapDurumu.onayli,
        ),
        throwsA(kuralHatasi('G20', 'Bu hesap artık yok.')),
      );
    });

    test('G21 yönetici kendini askıya alamaz', () async {
      final kimlik = (await giris(Hesap.yonetici)).auth.currentUser!.id;
      await expectLater(
        yonetici.durumDegistir(
          kimlik,
          HesapDurumu.askida,
          neden: 'Deneme nedeni',
        ),
        throwsA(kuralHatasi('G21', 'Kendi hesabınızı değiştiremezsiniz.')),
      );
    });

    for (final hesap in [Hesap.kurum1, Hesap.firma1, Hesap.denetci]) {
      test('G20 ${hesap.name} hesap onaylayamaz ve askıya alamaz', () async {
        final repository = KullaniciRepository(await giris(hesap));
        final hedef = await gecici('firma');
        for (final durum in [HesapDurumu.onayli, HesapDurumu.askida]) {
          await expectLater(
            repository.durumDegistir(hedef.id, durum, neden: 'Deneme nedeni'),
            throwsA(yetkiHatasi),
          );
        }
        final Kullanici(:durum) = await yonetici.kullanici(hedef.id);
        expect(durum, HesapDurumu.beklemede);
      });
    }

    test('G20 onay bekleyen hesap kendini onaylayamaz', () async {
      final hesap = await gecici('kurum');
      await expectLater(
        KullaniciRepository(hesap.istemci)
            .durumDegistir(hesap.id, HesapDurumu.onayli),
        throwsA(yetkiHatasi),
      );
    });

    test('askıya alınan firmanın verilmiş teklifi silinmez', () async {
      final ihale = await ihaleAc();
      final teklifId = await teklifVer(Hesap.firma3, ihale, 4850);
      final firma = (await yonetici.kullanicilar(HesapDurumu.onayli))
          .singleWhere((k) => k.eposta == Hesap.firma3.eposta);
      addTearDown(() => durumYaz(firma.id, 'onayli'));
      await durumYaz(firma.id, 'askida');
      await kapat(ihale);

      final kurum = await giris(Hesap.kurum1);
      final teklifler = await kurum
          .from('teklif')
          .select('id')
          .eq('ihale_id', ihale.id);
      expect(teklifler, [
        {'id': teklifId},
      ]);
    });
  });
}
