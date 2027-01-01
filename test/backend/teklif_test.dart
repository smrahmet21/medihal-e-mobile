@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/teklif.dart';
import 'package:medihale_mobil/models/teklif_sonucu.dart';
import 'package:medihale_mobil/repositories/teklif_repository.dart';

import 'ortak.dart';

const _sartlar = ['Steril olmalı.', 'Pudrasız olmalı.', 'Paketli olmalı.'];
const _kapaliMesaji =
    'Teklif yalnızca ihale açıkken verilebilir, değiştirilebilir veya geri çekilebilir.';
const _sartMesaji = 'Her şart için Karşılıyor veya Karşılamıyor seçin.';

typedef _Yanit = ({String sartId, bool karsiliyor, String aciklama});

/// Teklif kuralları uygulamanın kendi repository koduyla denenir. Kimin neyi gördüğü
/// gizlilik_test.dart dosyasındadır.
void main() {
  ortamiHazirla();

  Future<TeklifRepository> teklifler(Hesap hesap) async =>
      TeklifRepository(await giris(hesap));

  Future<List<String>> sartIdleri(DenemeIhalesi ihale) async {
    final satirlar = await servis
        .from('ihale_sarti')
        .select('id')
        .eq('ihale_id', ihale.id)
        .order('sira', ascending: true);
    return [for (final satir in satirlar) satir['id'] as String];
  }

  _Yanit yanit(String sartId, {bool karsiliyor = true, String not = ''}) =>
      (sartId: sartId, karsiliyor: karsiliyor, aciklama: not);

  /// Kurallara uyan taslak. Her test yalnızca denediği alanı değiştirir.
  Future<TeklifTaslagi> taslak({
    String? urun,
    int kurus = 4850,
    int teslim = 10,
    String aciklama = '',
    List<_Yanit> yanitlar = const [],
  }) async => (
    urunId: urun ?? await urunId(Hesap.firma1, 'Cerrahi Malzeme'),
    birimFiyatKurus: kurus,
    teslimGunu: teslim,
    aciklama: aciklama,
    yanitlar: yanitlar,
  );

  Future<TeklifDetayi?> kendiTeklifi(DenemeIhalesi ihale) async =>
      (await teklifler(Hesap.firma1)).firmaninTeklifi(
        ihale.id,
        firmaId: await kurulusId(Hesap.firma1, 'firma'),
      );

  Future<int> satirSayisi(DenemeIhalesi ihale) =>
      servis.from('teklif').count().eq('ihale_id', ihale.id);

  group('Teklif verme', () {
    test('F14 yazılanlar ve şart yanıtları sırasıyla okunur', () async {
      final ihale = await ihaleAc(sartlar: _sartlar);
      final [s1, s2, s3] = await sartIdleri(ihale);
      final repository = await teklifler(Hesap.firma1);
      // Yanıtlar ihaledeki sıradan farklı gönderilir.
      await repository.ver(
        ihale.id,
        await taslak(
          kurus: 4855,
          teslim: 12,
          aciklama: ' Kutuda 50 çift. ',
          yanitlar: [
            yanit(s3),
            yanit(s1),
            yanit(s2, karsiliyor: false, not: ' Pudralı da var. '),
          ],
        ),
      );

      final (:teklif, :yanitlar) = (await kendiTeklifi(ihale))!;
      expect(
        (teklif.ihaleId, teklif.ihaleBasligi, teklif.ihaleDurumu),
        (ihale.id, ihale.baslik, IhaleDurumu.acik),
      );
      expect(
        (teklif.kurumAdi, teklif.firmaAdi),
        ('Örnek Devlet Hastanesi', 'Örnek Medikal'),
      );
      expect(
        (teklif.birimFiyatKurus, teklif.miktar, teklif.birim),
        (4855, 100, 'çift'),
      );
      expect(teklif.toplamKurus, 485500);
      expect((teklif.teslimGunu, teklif.aciklama), (12, 'Kutuda 50 çift.'));
      expect(teklif.sonuc, TeklifSonucu.bekliyor);
      expect(teklif.sonTarih, DateTime.parse(gun(7)));
      expect(teklif.guncellendi, teklif.verildi);
      expect(
        [
          for (final y in yanitlar)
            (y.sartId, y.sira, y.sartMetni, y.karsiliyor, y.aciklama),
        ],
        [
          (s1, 1, 'Steril olmalı.', true, ''),
          (s2, 2, 'Pudrasız olmalı.', false, 'Pudralı da var.'),
          (s3, 3, 'Paketli olmalı.', true, ''),
        ],
      );

      final detay = await repository.detay(teklif.id);
      expect(detay.teklif.birimFiyatKurus, 4855);
      expect(detay.yanitlar, hasLength(3));
      final liste = await repository.firmaninTeklifleri(teklif.firmaId);
      expect(liste.where((t) => t.ihaleId == ihale.id), hasLength(1));
    });

    test('G13 ikinci gönderim aynı teklifin yerine geçer', () async {
      final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
      final [sart] = await sartIdleri(ihale);
      final repository = await teklifler(Hesap.firma1);
      await repository.ver(
        ihale.id,
        await taslak(aciklama: 'İlk.', yanitlar: [yanit(sart)]),
      );
      final ilk = (await kendiTeklifi(ihale))!.teklif;
      await repository.ver(
        ihale.id,
        await taslak(
          kurus: 4000,
          teslim: 5,
          yanitlar: [yanit(sart, karsiliyor: false)],
        ),
      );

      final (teklif: son, :yanitlar) = (await kendiTeklifi(ihale))!;
      expect((son.id, son.verildi), (ilk.id, ilk.verildi));
      expect(
        (son.birimFiyatKurus, son.teslimGunu, son.aciklama),
        (4000, 5, ''),
      );
      expect(son.guncellendi.isAfter(ilk.guncellendi), isTrue);
      expect(yanitlar.single.karsiliyor, isFalse);
      expect(await satirSayisi(ihale), 1);
    });

    test('G13 aynı anda gönderilen iki teklif tek satır bırakır', () async {
      final ihale = await ihaleAc();
      final repository = await teklifler(Hesap.firma1);
      final ortak = await taslak();
      await Future.wait([
        repository.ver(ihale.id, ortak),
        repository.ver(ihale.id, ortak),
      ]);
      expect(await satirSayisi(ihale), 1);
    });
  });

  group('G10 ürün', () {
    test('kategoride ürünü olmayan firma teklif veremez', () async {
      final ihale = await ihaleAc();
      final firma = await hesapAc('firma', durum: 'onayli');
      await expectLater(
        TeklifRepository(firma.istemci).ver(ihale.id, await taslak()),
        throwsA(
          kuralHatasi('G10', 'Teklif vermek için bu alanda ürün ekleyin.'),
        ),
      );
      expect(await satirSayisi(ihale), 0);
    });

    test('başka firmanın veya başka kategorinin ürünü kullanılamaz', () async {
      final ihale = await ihaleAc();
      final repository = await teklifler(Hesap.firma1);
      final firmaId = await kurulusId(Hesap.firma1, 'firma');
      final cerrahi = await urunTuru('Cerrahi eldiven');
      final baskaAlan = await servis
          .from('urun')
          .select('id')
          .eq('firma_id', firmaId)
          .neq('kategori_id', cerrahi.kategoriId)
          .limit(1)
          .single();
      for (final urun in [
        await urunId(Hesap.firma2, 'Cerrahi Malzeme'),
        baskaAlan['id'] as String,
      ]) {
        await expectLater(
          repository.ver(ihale.id, await taslak(urun: urun)),
          throwsA(
            kuralHatasi(
              'G10',
              'Bu alandaki kendi ürünlerinizden birini seçin.',
            ),
          ),
        );
      }
    });
  });

  group('G11 ihale durumu', () {
    test('yayın günü ve son gün dahil açıkken verilir', () async {
      final ihale = await ihaleAc(son: 0);
      await teklifVer(Hesap.firma1, ihale, 4850);
      expect(await satirSayisi(ihale), 1);
    });

    test('yakında, kapalı ve iptal ihalede verilemez, değiştirilemez, '
        'geri çekilemez', () async {
      final ihale = await ihaleAc();
      await teklifVer(Hesap.firma1, ihale, 4850);
      final repository = await teklifler(Hesap.firma1);
      final yeni = await taslak(kurus: 1);

      Future<void> reddeder(String durum) async {
        for (final islem in [
          () => repository.ver(ihale.id, yeni),
          () => repository.geriCek(ihale.id),
        ]) {
          await expectLater(
            islem(),
            throwsA(kuralHatasi('G11', _kapaliMesaji)),
            reason: durum,
          );
        }
      }

      await tarihYaz(ihale, 1, 7);
      await reddeder('yakında');
      await tarihYaz(ihale, -10, -1);
      await reddeder('kapalı');
      await tarihYaz(ihale, 0, 7);
      await servis
          .from('ihale')
          .update({
            'iptal_tarihi': DateTime.now().toUtc().toIso8601String(),
            'iptal_nedeni': 'Deneme için iptal edildi.',
          })
          .eq('id', ihale.id);
      await reddeder('iptal');
      expect((await kendiTeklifi(ihale))!.teklif.birimFiyatKurus, 4850);
    });

    test('silinmiş ihaleye verilemez', () async {
      await expectLater(
        (await teklifler(Hesap.firma1))
            .ver('00000000-0000-0000-0000-000000000000', await taslak()),
        throwsA(kuralHatasi('G11', 'Bu ihale artık yok.')),
      );
    });
  });

  test('G12 fiyat, teslim süresi ve açıklama sınırları', () async {
    final ihale = await ihaleAc();
    final repository = await teklifler(Hesap.firma1);
    for (final (ad, deger) in [
      ('en düşük fiyat', await taslak(kurus: 1)),
      ('en yüksek fiyat', await taslak(kurus: 1000000000)),
      ('en kısa teslim', await taslak(teslim: 1)),
      ('en uzun teslim', await taslak(teslim: 365)),
      ('en uzun açıklama', await taslak(aciklama: 'ş' * 1000)),
    ]) {
      await expectLater(repository.ver(ihale.id, deger), completes, reason: ad);
    }
    // K3: en büyük miktar ve en yüksek fiyatla bulunan toplamda kuruş kaybolmaz.
    await servis.from('ihale').update({'miktar': 1000000}).eq('id', ihale.id);
    await repository.ver(ihale.id, await taslak(kurus: 999999999));
    expect((await kendiTeklifi(ihale))!.teklif.toplamKurus, 999999999000000);
    for (final (ad, deger) in [
      ('fiyat 0', await taslak(kurus: 0)),
      ('eksi fiyat', await taslak(kurus: -1)),
      ('fiyat bir kuruş fazla', await taslak(kurus: 1000000001)),
      ('teslim 0', await taslak(teslim: 0)),
      ('teslim 366', await taslak(teslim: 366)),
      ('açıklama 1001', await taslak(aciklama: 'ş' * 1001)),
    ]) {
      await expectLater(
        repository.ver(ihale.id, deger),
        throwsA(kuralHatasi('G12')),
        reason: ad,
      );
    }
  });

  test('G23 her şarta tam bir yanıt gerekir', () async {
    final ihale = await ihaleAc(sartlar: ['Steril olmalı.', 'Paketli olmalı.']);
    final baska = await ihaleAc(sartlar: ['Başka ihalenin şartı.']);
    final [s1, s2] = await sartIdleri(ihale);
    final [yabanci] = await sartIdleri(baska);
    final repository = await teklifler(Hesap.firma1);

    for (final (ad, yanitlar) in [
      ('hiç yok', <_Yanit>[]),
      ('biri eksik', [yanit(s1)]),
      ('biri iki kez', [yanit(s1), yanit(s1)]),
      ('fazladan biri', [yanit(s1), yanit(s2), yanit(s2)]),
      ('başka ihalenin şartı', [yanit(s1), yanit(yabanci)]),
      ('ek olarak başka ihalenin', [yanit(s1), yanit(s2), yanit(yabanci)]),
    ]) {
      await expectLater(
        repository.ver(ihale.id, await taslak(yanitlar: yanitlar)),
        throwsA(kuralHatasi('G23', _sartMesaji)),
        reason: ad,
      );
    }
    expect(await satirSayisi(ihale), 0);

    await expectLater(
      repository.ver(
        ihale.id,
        await taslak(
          yanitlar: [
            yanit(s1, not: 'a' * 301),
            yanit(s2),
          ],
        ),
      ),
      throwsA(kuralHatasi('G23')),
    );
    await repository.ver(
      ihale.id,
      await taslak(
        yanitlar: [
          yanit(s1, not: 'a' * 300),
          yanit(s2),
        ],
      ),
    );
    expect(await satirSayisi(ihale), 1);
  });

  test(
    'geri çekilen teklif yanıtlarıyla silinir, yeniden verilebilir',
    () async {
      final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
      final ilk = await teklifVer(Hesap.firma1, ihale, 4850);
      final rakip = await teklifVer(Hesap.firma2, ihale, 5000);
      final repository = await teklifler(Hesap.firma1);

      await repository.geriCek(ihale.id);
      final kalan = await servis
          .from('teklif')
          .select('id')
          .eq('ihale_id', ihale.id);
      expect(kalan, [
        {'id': rakip},
      ]);
      expect(
        await servis.from('teklif_sart_yaniti').count().eq('teklif_id', ilk),
        0,
      );
      await expectLater(
        repository.geriCek(ihale.id),
        throwsA(kuralHatasi('G11', 'Bu ihalede teklifiniz yok.')),
      );

      await teklifVer(Hesap.firma1, ihale, 4700);
      expect(await satirSayisi(ihale), 2);
    },
  );

  group('Yetki', () {
    for (final hesap in Hesap.values) {
      if (hesap.name.startsWith('firma')) continue;
      test('${hesap.name} teklif veremez ve geri çekemez', () async {
        final ihale = await ihaleAc();
        await teklifVer(Hesap.firma1, ihale, 4850);
        final repository = await teklifler(hesap);
        await expectLater(
          repository.ver(ihale.id, await taslak(kurus: 1)),
          throwsA(yetkiHatasi),
        );
        await expectLater(repository.geriCek(ihale.id), throwsA(yetkiHatasi));
        expect((await kendiTeklifi(ihale))!.teklif.birimFiyatKurus, 4850);
      });
    }

    test('G20 onaysız firma teklif veremez', () async {
      final ihale = await ihaleAc();
      for (final durum in ['beklemede', 'askida']) {
        final firma = await hesapAc('firma', durum: durum);
        await expectLater(
          TeklifRepository(firma.istemci).ver(ihale.id, await taslak()),
          throwsA(yetkiHatasi),
          reason: durum,
        );
      }
    });

    test('G22 yetkisi kapatılan firma teklif veremez', () async {
      final ihale = await ihaleAc();
      const satir = {'rol_kodu': 'firma', 'yetki_kodu': 'teklif.ver'};
      addTearDown(() => servis.from('rol_yetki').upsert(satir));
      await servis.from('rol_yetki').delete().match(satir);
      await expectLater(
        (await teklifler(Hesap.firma1)).ver(ihale.id, await taslak()),
        throwsA(yetkiHatasi),
      );
    });

    test(
      'G14 görülemeyen teklif "bulunamadı" der, yetkiden söz etmez',
      () async {
        final ihale = await ihaleAc();
        final teklifId = await teklifVer(Hesap.firma1, ihale, 4850);
        await kapat(ihale);
        for (final hesap in [Hesap.firma2, Hesap.kurum2, Hesap.yonetici]) {
          final repository = await teklifler(hesap);
          final mesajlar = <String>[];
          // Var olan ile hiç olmayan teklifin yanıtı aynı olmalıdır.
          for (final id in [teklifId, '00000000-0000-0000-0000-000000000000']) {
            try {
              await repository.detay(id);
            } on UygulamaHatasi catch (hata) {
              mesajlar.add(hata.mesaj);
            }
          }
          expect(mesajlar, [
            'Teklif bulunamadı.',
            'Teklif bulunamadı.',
          ], reason: hesap.name);
        }
      },
    );
  });

  group('F16 gelen teklifler', () {
    test('G15 kapanınca karşılanan şart sayısıyla gelir', () async {
      final ihale = await ihaleAc(sartlar: _sartlar);
      final [s1, s2, s3] = await sartIdleri(ihale);
      await (await teklifler(Hesap.firma1)).ver(
        ihale.id,
        await taslak(
          yanitlar: [yanit(s1), yanit(s2), yanit(s3, karsiliyor: false)],
        ),
      );
      await teklifVer(Hesap.firma2, ihale, 5000);
      final repository = await teklifler(Hesap.kurum1);
      expect(await repository.ihaleninTeklifleri(ihale.id), isEmpty);

      await kapat(ihale);
      for (final hesap in [Hesap.kurum1, Hesap.denetci]) {
        final gelenler = await (await teklifler(hesap))
            .ihaleninTeklifleri(ihale.id);
        expect(
          {
            for (final gelen in gelenler)
              gelen.teklif.firmaAdi: (gelen.karsilanan, gelen.sartSayisi),
          },
          {'Örnek Medikal': (2, 3), 'Deneme Tıbbi Cihaz': (3, 3)},
          reason: hesap.name,
        );
      }
    });

    test('G20 sonradan askıya alınan firmanın teklifi adıyla kalır', () async {
      final ihale = await ihaleAc();
      final firma = await hesapAc('firma', durum: 'onayli');
      final kurulus = await servis
          .from('firma')
          .select('id, ad')
          .eq('profil_id', firma.id)
          .single();
      final cerrahi = await urunTuru('Cerrahi eldiven');
      final urun = await firma.istemci
          .from('urun')
          .insert({
            'firma_id': kurulus['id'],
            'kategori_id': cerrahi.kategoriId,
            'ad': 'Deneme Eldiveni',
            'aciklama': 'Backend testi ürünü.',
          })
          .select('id')
          .single();
      // Hesap silinmeden önce teklifi kalkmalıdır, son eklenen temizlik önce çalışır.
      addTearDown(
        () => servis.from('teklif').delete().eq('ihale_id', ihale.id),
      );
      await TeklifRepository(firma.istemci)
          .ver(ihale.id, await taslak(urun: urun['id'] as String));
      await durumYaz(firma.id, 'askida');
      await kapat(ihale);

      final gelen = await (await teklifler(Hesap.kurum1))
          .ihaleninTeklifleri(ihale.id);
      expect(
        (gelen.single.teklif.firmaAdi, gelen.single.teklif.urunAdi),
        (kurulus['ad'], 'Deneme Eldiveni'),
      );
    });
  });
}
