@Tags(['backend'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/bildirim.dart';
import 'package:medihale_mobil/repositories/bildirim_repository.dart';
import 'package:medihale_mobil/repositories/ihale_repository.dart';
import 'package:medihale_mobil/services/bildirim_akisi_service.dart';
import 'package:supabase/supabase.dart';

import 'ortak.dart';

/// Bildirimleri uygulamanın kendi repository ve Realtime koduyla dener.
void main() {
  ortamiHazirla();

  Future<BildirimRepository> bildirimler(Hesap hesap) async {
    final istemci = await giris(hesap);
    return BildirimRepository(istemci, BildirimAkisiService(istemci));
  }

  Future<List<Bildirim>> gelenler(Hesap hesap, DenemeIhalesi ihale) async => [
    for (final bildirim in await (await bildirimler(hesap)).bildirimler())
      if (bildirim.ihaleId == ihale.id) bildirim,
  ];

  /// Bildirimi sahibine doğrudan yazar. Gerçekte bunu veritabanı fonksiyonları yapar.
  Future<void> yaz(
    String profilId,
    String metin, {
    String? ihaleId,
    DateTime? zaman,
  }) => servis.from('bildirim').insert({
    'profil_id': profilId,
    'ihale_id': ihaleId,
    'tur': 'hesap',
    'metin': metin,
    if (zaman != null) 'olusturuldu': zaman.toUtc().toIso8601String(),
  });

  group('kime, hangi metin?', () {
    test('yeni ihale, alanında ürünü olan her firmaya bir kez gider', () async {
      // Aynı kategoride ikinci ürün ikinci bildirim üretmez.
      final firmaId = await kurulusId(Hesap.firma1, 'firma');
      final tur = await urunTuru('Cerrahi eldiven');
      final ikinci = await servis
          .from('urun')
          .insert({
            'firma_id': firmaId,
            'kategori_id': tur.kategoriId,
            'ad': 'İkinci deneme ürünü',
            'aciklama': 'Backend testi ürünü.',
          })
          .select('id')
          .single();
      addTearDown(
        () => servis.from('urun').delete().eq('id', ikinci['id'] as Object),
      );

      final ihale = await ihaleAc();
      final gelen = (await gelenler(Hesap.firma1, ihale)).single;
      expect(gelen.tur, BildirimTuru.yeniIhale);
      expect(gelen.metin, endsWith(' alanında yeni ihale: ${ihale.baslik}'));
      expect(gelen.okundu, isFalse);

      for (final hesap in [Hesap.kurum1, Hesap.denetci, Hesap.yonetici]) {
        expect(await gelenler(hesap, ihale), isEmpty, reason: hesap.name);
      }
    });

    test('tercihi kapalı firma yeni ihaleyi almaz, iptali alır', () async {
      final firma = await giris(Hesap.firma1);
      final profilId = firma.auth.currentUser!.id;
      Future<void> tercih({required bool acik}) => servis
          .from('bildirim_tercihi')
          .update({'yeni_ihale': acik})
          .eq('profil_id', profilId);
      addTearDown(() => tercih(acik: true));
      await tercih(acik: false);

      final ihale = await ihaleAc();
      expect(await gelenler(Hesap.firma1, ihale), isEmpty);

      await IhaleRepository(firma).takipEt(ihale.id, profilId: profilId);
      await IhaleRepository(await giris(Hesap.kurum1))
          .iptalEt(ihale.id, neden: 'İhtiyaç ortadan kalktı.');
      final gelen = (await gelenler(Hesap.firma1, ihale)).single;
      expect(gelen.tur, BildirimTuru.iptal);
      expect(gelen.metin, '${ihale.baslik} ihalesi iptal edildi.');
    });

    test(
      'G14 iptali teklif veren de takip eden de aynı metinle alır',
      () async {
        final ihale = await ihaleAc();
        await teklifVer(Hesap.firma1, ihale, 7319);
        final takip = await giris(Hesap.firma2);
        await IhaleRepository(takip)
            .takipEt(ihale.id, profilId: takip.auth.currentUser!.id);
        await IhaleRepository(await giris(Hesap.kurum1))
            .iptalEt(ihale.id, neden: 'İhtiyaç ortadan kalktı.');

        for (final (hesap, gelir) in [
          (Hesap.firma1, true),
          (Hesap.firma2, true),
          (Hesap.firma3, false),
        ]) {
          expect(
            [
              for (final b in await gelenler(hesap, ihale))
                if (b.tur == BildirimTuru.iptal) b.metin,
            ],
            [if (gelir) '${ihale.baslik} ihalesi iptal edildi.'],
            reason: hesap.name,
          );
        }
      },
    );
  });

  group('okuma ve silme', () {
    test('sayfalar yeniden eskiye, atlamadan gelir; sayı doğrudur', () async {
      final hesap = await hesapAc('firma', durum: 'onayli');
      final depo = BildirimRepository(
        hesap.istemci,
        BildirimAkisiService(hesap.istemci),
      );
      final once = await depo.okunmamisSayisi();
      // İkişer bildirim aynı anda oluşmuş gibi: sıra yine de kesin olmalı.
      final baslangic = DateTime.utc(2030);
      await servis.from('bildirim').insert([
        for (var i = 0; i < 35; i++)
          {
            'profil_id': hesap.id,
            'tur': 'hesap',
            'metin': 'Bildirim $i',
            'olusturuldu': baslangic
                .add(Duration(minutes: i ~/ 2))
                .toIso8601String(),
          },
      ]);

      final ilk = await depo.bildirimler();
      final ikinci = await depo.bildirimler(atla: ilk.length);
      expect(ilk, hasLength(BildirimRepository.sayfaBoyu));
      expect(ikinci, hasLength(5 + once));
      expect({
        for (final b in [...ilk, ...ikinci]) b.id,
      }, hasLength(35 + once));
      expect(ilk.first.metin, 'Bildirim 34');
      final zamanlar = [for (final b in ilk) b.olusturuldu];
      expect(zamanlar, [...zamanlar]..sort((a, b) => b.compareTo(a)));
      expect(await depo.okunmamisSayisi(), 35 + once);

      await depo.okunduYap(ilk.first.id);
      expect(await depo.okunmamisSayisi(), 34 + once);
      expect((await depo.bildirimler()).first.okundu, isTrue);

      await depo.sil(ilk.first.id);
      expect((await depo.bildirimler()).first.id, ilk[1].id);

      await depo.hepsiniOkunduYap();
      expect(await depo.okunmamisSayisi(), 0);
      await depo.hepsiniOkunduYap();
    });

    test('başkasının bildirimi okunmaz, okundu yapılmaz, silinmez', () async {
      final ihale = await ihaleAc();
      final kayit = (await gelenler(Hesap.firma1, ihale)).single;
      final rakip = await bildirimler(Hesap.firma2);

      expect([
        for (final b in await rakip.bildirimler()) b.id,
      ], isNot(contains(kayit.id)));
      await expectLater(rakip.okunduYap(kayit.id), throwsA(yetkiHatasi));
      await expectLater(rakip.sil(kayit.id), throwsA(yetkiHatasi));
      await rakip.hepsiniOkunduYap();
      expect((await gelenler(Hesap.firma1, ihale)).single.okundu, isFalse);
    });
  });

  group('canlı akış', () {
    /// Akışı dinler, kanal kurulunca döner. Gelen bildirimler listede birikir.
    Future<({List<Bildirim> gelenler, StreamSubscription<void> abonelik})>
    dinle(Hesap hesap, {String? profilId}) async {
      final istemci = await giris(hesap);
      final gelenler = <Bildirim>[];
      final kuruldu = Completer<void>();
      final abonelik =
          BildirimRepository(istemci, BildirimAkisiService(istemci))
              .yeniler(profilId ?? istemci.auth.currentUser!.id)
              .listen((bildirim) {
                if (bildirim != null) return gelenler.add(bildirim);
                if (!kuruldu.isCompleted) kuruldu.complete();
              });
      addTearDown(abonelik.cancel);
      await kuruldu.future.timeout(const Duration(seconds: 20));
      return (gelenler: gelenler, abonelik: abonelik);
    }

    /// Koşul sağlanana kadar bekler. Sağlanmazsa karşılaştırma testin kendisindedir.
    Future<void> bekle(bool Function() kosul) async {
      for (var i = 0; i < 100 && !kosul(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }

    test('ihale açılınca firmaya yenilemeden gelir', () async {
      final firma = await dinle(Hesap.firma1);
      final ihale = await ihaleAc();
      await bekle(() => firma.gelenler.isNotEmpty);

      final gelen = firma.gelenler.single;
      final kayitli = (await gelenler(Hesap.firma1, ihale)).single;
      expect(gelen.id, kayitli.id);
      expect(gelen.ihaleId, ihale.id);
      expect(gelen.metin, kayitli.metin);
      expect(gelen.olusturuldu, kayitli.olusturuldu);
    });

    test('G14 başkasının bildirimi, kimliği istense de gelmez', () async {
      final sahibi = await giris(Hesap.firma1);
      final profilId = sahibi.auth.currentUser!.id;
      final sahip = await dinle(Hesap.firma1);
      final rakip = await dinle(Hesap.firma2, profilId: profilId);
      addTearDown(
        () => servis.from('bildirim').delete().eq('metin', 'Gizli deneme'),
      );

      await yaz(profilId, 'Gizli deneme');
      await bekle(() => sahip.gelenler.isNotEmpty);
      // Sahibine ulaştıktan sonra rakibe ulaşması için de süre tanınır.
      await Future<void>.delayed(const Duration(seconds: 2));
      expect([for (final b in sahip.gelenler) b.metin], ['Gizli deneme']);
      expect(rakip.gelenler, isEmpty);
    });

    test('dinleyici ayrılınca kanal kapanır', () async {
      final SupabaseClient istemci = await giris(Hesap.firma3);
      final firma = await dinle(Hesap.firma3);
      expect(istemci.getChannels(), hasLength(1));
      await firma.abonelik.cancel();
      expect(istemci.getChannels(), isEmpty);
    });
  });
}
