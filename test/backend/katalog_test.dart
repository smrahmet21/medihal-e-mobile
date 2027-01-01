@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/urun.dart';
import 'package:medihale_mobil/repositories/firma_repository.dart';
import 'package:medihale_mobil/repositories/katalog_repository.dart';
import 'package:medihale_mobil/repositories/urun_repository.dart';

import '../destek/dokuman.dart';
import 'ortak.dart';

/// Ürün ve kategori sorguları uygulamanın kendi repository koduyla denenir.
void main() {
  ortamiHazirla();

  Matcher kuralHatasi(String mesaj, [String? kural]) => isA<KuralHatasi>()
      .having((h) => h.mesaj, 'mesaj', mesaj)
      .having((h) => h.kural, 'kural', kural);

  Future<UrunRepository> urunler(Hesap hesap) async =>
      UrunRepository(await giris(hesap));

  Future<String> firmaId(Hesap firma) async {
    final satir = await servis
        .from('firma')
        .select('id, profil!inner(eposta)')
        .eq('profil.eposta', firma.eposta)
        .single();
    return satir['id'] as String;
  }

  Future<int> kategoriId(String ad) async {
    final satir = await servis
        .from('kategori')
        .select('id')
        .eq('ad', ad)
        .single();
    return satir['id'] as int;
  }

  var sayac = 0;

  /// Uygulamanın koduyla ürün ekler, test bitince siler.
  Future<Urun> urunEkle(
    Hesap firma, {
    String kategori = 'Hastane Mobilyası',
  }) async {
    final ad =
        'Deneme Ürünü ${DateTime.now().microsecondsSinceEpoch}${sayac++}';
    final repository = await urunler(firma);
    final id = await firmaId(firma);
    await repository.ekle(
      firmaId: id,
      kategoriId: await kategoriId(kategori),
      ad: ad,
      aciklama: 'Backend testi ürünü.',
    );
    final urun = (await repository.firmaninUrunleri(id))
        .singleWhere((u) => u.ad == ad);
    addTearDown(() => servis.from('urun').delete().eq('id', urun.id));
    return urun;
  }

  /// Ürünün veritabanındaki son hali, silindiyse `null`.
  Future<Map<String, dynamic>?> satir(Urun urun) => servis
      .from('urun')
      .select('ad, aciklama, kategori_id')
      .eq('id', urun.id)
      .maybeSingle();

  group('Katalog', () {
    test('F06 kategoriler ve renkleri docs/04 ile aynıdır', () async {
      final kategoriler = await KatalogRepository(await giris(Hesap.firma1))
          .kategoriler();
      expect({for (final k in kategoriler) k.ad: k.renk}, kategoriRenkleri());
      expect(kategoriler.every((k) => k.aktif), isTrue);
      expect(
        [for (final k in kategoriler) k.ad],
        [
          'Cerrahi Malzeme',
          'Hastane Mobilyası',
          'İlaç',
          'Laboratuvar',
          'Sarf Malzemesi',
          'Tıbbi Cihaz',
        ],
      );
    });

    test('F06 her ürün türünün kategorisi, birimi ve görseli vardır', () async {
      final katalog = KatalogRepository(await giris(Hesap.kurum1));
      final kategoriler = {for (final k in await katalog.kategoriler()) k.id};
      final turler = await katalog.urunTurleri();
      expect(turler, hasLength(18));
      for (final tur in turler) {
        expect(kategoriler, contains(tur.kategoriId), reason: tur.ad);
        expect(['çift', 'adet', 'kutu', 'şişe'], contains(tur.birim));
        expect(tur.gorsel, endsWith('.jpg'), reason: tur.ad);
      }
    });
  });

  group('Kendi ürünü', () {
    test('F07 firma ürün ekler, düzenler ve siler', () async {
      final repository = await urunler(Hesap.firma1);
      final urun = await urunEkle(Hesap.firma1);
      expect(urun.kategori.ad, 'Hastane Mobilyası');
      expect(urun.aciklama, 'Backend testi ürünü.');
      expect(urun.firmaId, await firmaId(Hesap.firma1));

      final yeniKategori = await kategoriId('İlaç');
      await repository.guncelle(
        urun.id,
        kategoriId: yeniKategori,
        ad: urun.ad,
        aciklama: 'Değişti.',
      );
      expect(await satir(urun), {
        'ad': urun.ad,
        'aciklama': 'Değişti.',
        'kategori_id': yeniKategori,
      });

      await repository.sil(urun.id);
      expect(await satir(urun), isNull);
    });

    test('sınırları formla birlikte veritabanı da uygular', () async {
      final urun = await urunEkle(Hesap.firma1);
      final repository = await urunler(Hesap.firma1);
      Future<void> yaz(int ad, int aciklama) => repository.guncelle(
        urun.id,
        kategoriId: urun.kategori.id,
        ad: 'a' * ad,
        aciklama: 'b' * aciklama,
      );

      for (final uzunluk in [1, 121]) {
        await expectLater(
          yaz(uzunluk, 10),
          throwsA(kuralHatasi('Ürün adı 2 ile 120 karakter arasında olmalı.')),
        );
      }
      for (final uzunluk in [0, 501]) {
        await expectLater(
          yaz(10, uzunluk),
          throwsA(kuralHatasi('Açıklama 1 ile 500 karakter arasında olmalı.')),
        );
      }
      await yaz(2, 1);
      await yaz(120, 500);
    });
  });

  group('Firmalar', () {
    test('F08 her rol firmaları ürün özetiyle görür', () async {
      for (final hesap in [
        Hesap.kurum1,
        Hesap.firma1,
        Hesap.yonetici,
        Hesap.denetci,
      ]) {
        final firmalar = await FirmaRepository(await giris(hesap)).firmalar();
        final firma1 = await firmaId(Hesap.firma1);
        final ornek = firmalar.singleWhere((f) => f.id == firma1);
        final urunSayisi = await servis
            .from('urun')
            .count()
            .eq('firma_id', firma1);
        expect(ornek.urunSayisi, urunSayisi, reason: hesap.name);
        expect(ornek.kategoriler, isNotEmpty);
        expect(ornek.sehirAdi, isNotEmpty);
      }
    });

    test(
      'F08 firma detayı ürünleriyle gelir, olmayan firma söylenir',
      () async {
        final repository = FirmaRepository(await giris(Hesap.kurum1));
        final urun = await urunEkle(Hesap.firma1);
        final detay = await repository.detay(urun.firmaId);
        expect(detay.firma.urunSayisi, detay.urunler.length);
        expect(detay.urunler.map((u) => u.id), contains(urun.id));

        await expectLater(
          repository.detay('00000000-0000-0000-0000-000000000000'),
          throwsA(kuralHatasi('Bu firma bulunamadı.')),
        );
      },
    );

    test('G20 onaysız firma ve ürünleri başkalarına görünmez', () async {
      final firma = await hesapAc('firma', durum: 'onayli');
      final satir = await servis
          .from('firma')
          .select('id, ad')
          .eq('profil_id', firma.id)
          .single();
      final id = satir['id'] as String;
      await UrunRepository(firma.istemci).ekle(
        firmaId: id,
        kategoriId: await kategoriId('Laboratuvar'),
        ad: 'Deneme Ürünü',
        aciklama: 'Backend testi ürünü.',
      );

      for (final (durum, gorunur) in [
        ('onayli', true),
        ('askida', false),
        ('beklemede', false),
      ]) {
        await durumYaz(firma.id, durum);
        for (final hesap in [
          Hesap.kurum1,
          Hesap.firma1,
          Hesap.denetci,
          Hesap.yonetici,
        ]) {
          final neden = '${hesap.name}, $durum';
          final istemci = await giris(hesap);
          final firmalar = await FirmaRepository(istemci).firmalar();
          expect(firmalar.any((f) => f.id == id), gorunur, reason: neden);
          if (hesap == Hesap.yonetici) continue;

          final urunler = await istemci
              .from('urun')
              .select('id')
              .eq('firma_id', id);
          expect(urunler, hasLength(gorunur ? 1 : 0), reason: neden);
          if (!gorunur) {
            await expectLater(
              FirmaRepository(istemci).detay(id),
              throwsA(kuralHatasi('Bu firma bulunamadı.')),
              reason: neden,
            );
          }
        }
        // Onaylayacağı hesabın adını yönetici her durumda okur.
        final ad = await (await giris(Hesap.yonetici))
            .from('firma')
            .select('ad')
            .eq('id', id)
            .single();
        expect(ad['ad'], satir['ad'], reason: durum);
      }
    });

    test('F08 firmanın iletişim ve vergi bilgisi başkasına gelmez', () async {
      final kurum = await giris(Hesap.kurum1);
      final satirlar = await kurum
          .from('firma')
          .select('*, profil(eposta, telefon, vergi_no)');
      expect(satirlar, isNotEmpty);
      for (final satir in satirlar) {
        expect(satir['profil'], isNull);
        expect(
          satir.keys,
          unorderedEquals([
            'id',
            'profil_id',
            'ad',
            'sehir_id',
            'tanitim',
            'profil',
          ]),
        );
      }
    });
  });

  group('Yetki', () {
    test('firma başka firmanın ürününü değiştiremez ve silemez', () async {
      final urun = await urunEkle(Hesap.firma1);
      final once = await satir(urun);
      final rakip = await urunler(Hesap.firma2);

      await expectLater(
        rakip.guncelle(
          urun.id,
          kategoriId: urun.kategori.id,
          ad: 'Ele geçirildi',
          aciklama: 'Değişti.',
        ),
        throwsA(isA<YetkiHatasi>()),
      );
      await expectLater(rakip.sil(urun.id), throwsA(isA<YetkiHatasi>()));
      expect(await satir(urun), once);
    });

    test('firma başka firma adına ürün ekleyemez', () async {
      final rakip = await urunler(Hesap.firma2);
      await expectLater(
        rakip.ekle(
          firmaId: await firmaId(Hesap.firma1),
          kategoriId: await kategoriId('İlaç'),
          ad: 'Başkası adına',
          aciklama: 'Eklenmemeli.',
        ),
        throwsA(isA<YetkiHatasi>()),
      );
    });

    for (final hesap in [Hesap.kurum1, Hesap.yonetici, Hesap.denetci]) {
      test('${hesap.name} ürün ekleyemez, değiştiremez, silemez', () async {
        final urun = await urunEkle(Hesap.firma1);
        final once = await satir(urun);
        final repository = await urunler(hesap);
        for (final istek in [
          () => repository.ekle(
            firmaId: urun.firmaId,
            kategoriId: urun.kategori.id,
            ad: 'Yetkisiz ürün',
            aciklama: 'Eklenmemeli.',
          ),
          () => repository.guncelle(
            urun.id,
            kategoriId: urun.kategori.id,
            ad: 'Yetkisiz ad',
            aciklama: 'Değişmemeli.',
          ),
          () => repository.sil(urun.id),
        ]) {
          await expectLater(istek(), throwsA(isA<YetkiHatasi>()));
        }
        expect(await satir(urun), once);
      });
    }
  });

  test('G10 teklifte kullanılan ürün silinemez, kategorisi değişmez, adı değişir', () async {
    // Bu kategoride firmanın başka ürünü yoktur, teklif denenen ürünle verilir.
    final urun = await urunEkle(Hesap.firma1);
    final ihale = await ihaleAc(urun: 'Sedye');
    await teklifVer(Hesap.firma1, ihale, 4800);
    final repository = await urunler(Hesap.firma1);

    await expectLater(
      repository.sil(urun.id),
      throwsA(kuralHatasi('Bu ürünle verilmiş teklif var, silinemez.')),
    );
    await expectLater(
      repository.guncelle(
        urun.id,
        kategoriId: await kategoriId('İlaç'),
        ad: urun.ad,
        aciklama: urun.aciklama,
      ),
      throwsA(
        kuralHatasi(
          'Bu ürünle verilmiş teklif var, kategorisi değiştirilemez.',
          'G10',
        ),
      ),
    );
    await repository.guncelle(
      urun.id,
      kategoriId: urun.kategori.id,
      ad: urun.ad,
      aciklama: 'Açıklaması değişebilir.',
    );
    expect(await satir(urun), {
      'ad': urun.ad,
      'aciklama': 'Açıklaması değişebilir.',
      'kategori_id': urun.kategori.id,
    });
  });
}
