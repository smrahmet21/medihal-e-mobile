@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/kategori.dart';
import 'package:medihale_mobil/models/urun.dart';
import 'package:medihale_mobil/models/urun_turu.dart';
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

  group('Kategori yönetimi', () {
    late KatalogRepository yonetici;
    setUpAll(() async {
      yonetici = KatalogRepository(await giris(Hesap.yonetici));
    });

    /// Kategoriyi ve ürün türünü uygulamanın koduyla ekler, test bitince siler.
    Future<({Kategori kategori, UrunTuru tur})> ekle() async {
      final ad = 'Deneme ${DateTime.now().microsecondsSinceEpoch}${sayac++}';
      addTearDown(() async {
        for (final kayit in [
          'Deneme %',
          'Röntgen filmi %',
          'Ultrason jeli %',
        ]) {
          await servis
              .from('islem_kaydi')
              .delete()
              .or('islem.like.kategori.%,islem.like.urun_turu.%')
              .like('aciklama', kayit);
        }
      });
      await yonetici.kategoriKaydet(ad: ad, renk: '#1F5A9C');
      final kategori = (await yonetici.kategoriler()).singleWhere(
        (k) => k.ad == ad,
      );
      addTearDown(() => servis.from('kategori').delete().eq('id', kategori.id));
      await yonetici.urunTuruKaydet(
        kategoriId: kategori.id,
        ad: 'Röntgen filmi',
        birim: 'kutu',
      );
      addTearDown(
        () => servis.from('urun_turu').delete().eq('kategori_id', kategori.id),
      );
      final tur = (await yonetici.urunTurleri()).singleWhere(
        (t) => t.kategoriId == kategori.id,
      );
      return (kategori: kategori, tur: tur);
    }

    Future<Object?> ihaleDene(Kategori kategori, UrunTuru tur) async {
      final kurum = await giris(Hesap.kurum1);
      final baslik = 'Deneme İhalesi ${kategori.ad}';
      final id = await kurum.rpc<String>(
        'ihale_kaydet',
        params: {
          'p_id': null,
          'p_baslik': baslik,
          'p_aciklama': 'Kategori testi için açılmış ihale.',
          'p_kategori_id': kategori.id,
          'p_urun_turu_id': tur.id,
          'p_miktar': 10,
          'p_yayin_tarihi': gun(0),
          'p_son_tarih': gun(3),
          'p_sartlar': <String>[],
        },
      );
      addTearDown(() => ihaleTemizle(id, baslik));
      return id;
    }

    test('F06 yönetici kategori ve ürün türü ekler, düzenler', () async {
      final (:kategori, :tur) = await ekle();
      expect(
        (kategori.renk, kategori.aktif, kategori.gorsel),
        ('#1F5A9C', true, null),
      );
      expect((tur.ad, tur.birim, tur.aktif), ('Röntgen filmi', 'kutu', true));

      await yonetici.kategoriKaydet(
        id: kategori.id,
        ad: '${kategori.ad} yeni',
        renk: '#A3305A',
      );
      await yonetici.urunTuruKaydet(
        id: tur.id,
        kategoriId: kategori.id,
        ad: 'Ultrason jeli',
        birim: 'şişe',
      );
      final yeni = (await yonetici.kategoriler()).singleWhere(
        (k) => k.id == kategori.id,
      );
      expect((yeni.ad, yeni.renk), ('${kategori.ad} yeni', '#A3305A'));
      final yeniTur = (await yonetici.urunTurleri()).singleWhere(
        (t) => t.id == tur.id,
      );
      expect((yeniTur.ad, yeniTur.birim), ('Ultrason jeli', 'şişe'));
    });

    test('aynı ad ikinci kez eklenemez', () async {
      final (:kategori, :tur) = await ekle();
      await expectLater(
        yonetici.kategoriKaydet(ad: kategori.ad, renk: '#1F5A9C'),
        throwsA(kuralHatasi('Bu adda bir kategori zaten var.')),
      );
      await expectLater(
        yonetici.urunTuruKaydet(
          kategoriId: kategori.id,
          ad: tur.ad,
          birim: 'adet',
        ),
        throwsA(kuralHatasi('Bu kategoride bu adda bir ürün türü zaten var.')),
      );
    });

    test('sınırları ve birimleri veritabanı da uygular', () async {
      final (:kategori, :tur) = await ekle();
      for (final uzunluk in [1, 41]) {
        await expectLater(
          yonetici.kategoriKaydet(
            id: kategori.id,
            ad: 'a' * uzunluk,
            renk: '#1F5A9C',
          ),
          throwsA(
            kuralHatasi('Kategori adı 2 ile 40 karakter arasında olmalı.'),
          ),
        );
      }
      await expectLater(
        yonetici.kategoriKaydet(id: kategori.id, ad: kategori.ad, renk: 'mavi'),
        throwsA(kuralHatasi('Listeden bir renk seçin.')),
      );
      for (final uzunluk in [1, 61]) {
        await expectLater(
          yonetici.urunTuruKaydet(
            id: tur.id,
            kategoriId: kategori.id,
            ad: 'a' * uzunluk,
            birim: 'adet',
          ),
          throwsA(
            kuralHatasi('Ürün türü adı 2 ile 60 karakter arasında olmalı.'),
          ),
        );
      }
      await expectLater(
        yonetici.urunTuruKaydet(
          id: tur.id,
          kategoriId: kategori.id,
          ad: tur.ad,
          birim: 'metre',
        ),
        throwsA(kuralHatasi('Listeden bir birim seçin.')),
      );
      for (final birim in UrunTuru.birimler) {
        await yonetici.urunTuruKaydet(
          id: tur.id,
          kategoriId: kategori.id,
          ad: tur.ad,
          birim: birim,
        );
      }
    });

    test(
      'G3 pasif kategoriyle ihale açılamaz, eski ihale görünmeye devam eder',
      () async {
        final (:kategori, :tur) = await ekle();
        final id = await ihaleDene(kategori, tur);

        await yonetici.kategoriAktifligi(kategori.id, aktif: false);
        await reddedilir(ihaleDene(kategori, tur), 'P0001', kural: 'G3');
        final eski = await (await giris(Hesap.firma1))
            .from('ihale_ozeti')
            .select('kategori_adi')
            .eq('id', id!)
            .single();
        expect(eski['kategori_adi'], kategori.ad);

        await yonetici.kategoriAktifligi(kategori.id, aktif: true);
        await ihaleTemizle(id as String, 'Deneme İhalesi ${kategori.ad}');
        expect(await ihaleDene(kategori, tur), isNotNull);
      },
    );

    test('pasif ürün türüyle ihale açılamaz', () async {
      final (:kategori, :tur) = await ekle();
      await yonetici.urunTuruAktifligi(tur.id, aktif: false);
      await reddedilir(ihaleDene(kategori, tur), 'P0001', kural: 'G9');
    });

    test('kategoriyi yönetici de silemez', () async {
      final (:kategori, :tur) = await ekle();
      final istemci = await giris(Hesap.yonetici);
      await yetkisiz(istemci.from('urun_turu').delete().eq('id', tur.id));
      await yetkisiz(istemci.from('kategori').delete().eq('id', kategori.id));
    });

    for (final hesap in [Hesap.kurum1, Hesap.firma1, Hesap.denetci]) {
      test('${hesap.name} kategori ve ürün türü yazamaz', () async {
        final (:kategori, :tur) = await ekle();
        final katalog = KatalogRepository(await giris(hesap));
        for (final istek in [
          () => katalog.kategoriKaydet(ad: 'Yetkisiz', renk: '#1F5A9C'),
          () => katalog.kategoriKaydet(
            id: kategori.id,
            ad: 'Yetkisiz',
            renk: '#1F5A9C',
          ),
          () => katalog.kategoriAktifligi(kategori.id, aktif: false),
          () => katalog.urunTuruKaydet(
            kategoriId: kategori.id,
            ad: 'Yetkisiz tür',
            birim: 'adet',
          ),
          () => katalog.urunTuruAktifligi(tur.id, aktif: false),
        ]) {
          await expectLater(istek(), throwsA(isA<YetkiHatasi>()));
        }
        final sonra = (await yonetici.kategoriler()).singleWhere(
          (k) => k.id == kategori.id,
        );
        expect((sonra.ad, sonra.aktif), (kategori.ad, true));
      });
    }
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
