@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/ihale.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/teklif_sonucu.dart';
import 'package:medihale_mobil/repositories/ihale_repository.dart';

import 'ortak.dart';

/// İhale kuralları ve sorguları uygulamanın kendi repository koduyla denenir.
void main() {
  ortamiHazirla();

  Matcher kuralHatasi(String kural, [String? mesaj]) {
    final hata = isA<KuralHatasi>().having((h) => h.kural, 'kural', kural);
    return mesaj == null ? hata : hata.having((h) => h.mesaj, 'mesaj', mesaj);
  }

  final yetkiHatasi = isA<YetkiHatasi>();

  Future<IhaleRepository> ihaleler(Hesap hesap) async =>
      IhaleRepository(await giris(hesap));

  Future<String> profilId(Hesap hesap) async =>
      (await giris(hesap)).auth.currentUser!.id;

  Future<String> kurulusId(Hesap hesap, String tablo) async {
    final satir = await servis
        .from(tablo)
        .select('id')
        .eq('profil_id', await profilId(hesap))
        .single();
    return satir['id'] as String;
  }

  Future<({int id, int kategoriId})> urunTuru(String ad) async {
    final satir = await servis
        .from('urun_turu')
        .select('id, kategori_id')
        .eq('ad', ad)
        .single();
    return (id: satir['id'] as int, kategoriId: satir['kategori_id'] as int);
  }

  var sayac = 0;
  String benzersiz() => '${DateTime.now().microsecondsSinceEpoch}${sayac++}';
  DateTime tarih(int fark) => DateTime.parse(gun(fark));

  /// Kurallara uyan taslak. Her test yalnızca denediği alanı değiştirir.
  /// Hiçbir örnek firmanın ürünü olmadığı için sedye ihalesi kimseye bildirim göndermez.
  Future<IhaleTaslagi> taslak({
    String? baslik,
    String aciklama = 'Backend testi ihalesi.',
    String urun = 'Sedye',
    int? kategoriId,
    int miktar = 100,
    DateTime? yayin,
    DateTime? son,
    List<String> sartlar = const [],
  }) async {
    final tur = await urunTuru(urun);
    return (
      baslik: baslik ?? 'Deneme ${benzersiz()}',
      aciklama: aciklama,
      kategoriId: kategoriId ?? tur.kategoriId,
      urunTuruId: tur.id,
      miktar: miktar,
      yayinTarihi: yayin ?? tarih(0),
      sonTarih: son ?? tarih(7),
      sartlar: sartlar,
    );
  }

  /// Uygulamanın koduyla kaydeder, test bitince siler.
  Future<String> kaydet(
    IhaleTaslagi taslak, {
    Hesap kurum = Hesap.kurum1,
  }) async {
    final id = await (await ihaleler(kurum)).kaydet(taslak);
    addTearDown(() => ihaleTemizle(id, taslak.baslik.trim()));
    return id;
  }

  Future<Ihale> oku(String id, [Hesap hesap = Hesap.kurum1]) async =>
      (await (await ihaleler(hesap)).detay(id)).kayit.ihale;

  Future<Map<String, dynamic>?> satir(String id) =>
      servis.from('ihale').select().eq('id', id).maybeSingle();

  /// Yetkiyi rolden kaldırır, test bitince geri verir.
  Future<void> yetkiyiKapat(String rol, String yetki) async {
    final satir = {'rol_kodu': rol, 'yetki_kodu': yetki};
    addTearDown(() => servis.from('rol_yetki').upsert(satir));
    await servis.from('rol_yetki').delete().match(satir);
  }

  group('İhale açma', () {
    test('F10 yazılan bilgiler ve şartlar sırasıyla okunur', () async {
      final gonderilen = await taslak(
        baslik: '  <b>deneme</b> ${benzersiz()} ',
        urun: 'Cerrahi eldiven',
        miktar: 5000,
        yayin: tarih(2),
        son: tarih(9),
        sartlar: ['Steril olmalı.', ' Pudrasız olmalı. ', 'Paketli olmalı.'],
      );
      final id = await kaydet(gonderilen);
      final detay = await (await ihaleler(Hesap.denetci)).detay(id);
      final ihale = detay.kayit.ihale;

      expect(ihale.baslik, gonderilen.baslik.trim()); // G6
      expect(ihale.aciklama, gonderilen.aciklama);
      expect(ihale.kurumId, await kurulusId(Hesap.kurum1, 'kurum'));
      expect(
        (ihale.kurumAdi, ihale.sehirAdi),
        ('Örnek Devlet Hastanesi', 'Ankara'),
      );
      expect(
        (ihale.kategoriAdi, ihale.urunAdi, ihale.birim, ihale.gorsel),
        ('Cerrahi Malzeme', 'Cerrahi eldiven', 'çift', 'cerrahi-eldiven.jpg'),
      );
      expect(ihale.miktar, 5000);
      expect((ihale.yayinTarihi, ihale.sonTarih), (tarih(2), tarih(9)));
      expect((ihale.durum, ihale.kalanGun), (IhaleDurumu.yakinda, 9));
      expect((ihale.iptalNedeni, ihale.takipte), (null, false));
      expect(
        [for (final sart in detay.sartlar) (sart.sira, sart.metin)],
        [
          (1, 'Steril olmalı.'),
          (2, 'Pudrasız olmalı.'),
          (3, 'Paketli olmalı.'),
        ],
      );
    });

    test('F19 o alanda ürünü olan firmalara bildirim gider', () async {
      final id = await kaydet(await taslak(urun: 'Cerrahi eldiven'));
      final satirlar = await servis
          .from('bildirim')
          .select('profil_id, tur')
          .eq('ihale_id', id);
      expect(
        [for (final satir in satirlar) satir['profil_id']],
        unorderedEquals([
          await profilId(Hesap.firma1),
          await profilId(Hesap.firma2),
          await profilId(Hesap.firma3),
        ]),
      );
      expect({for (final satir in satirlar) satir['tur']}, {'yeni_ihale'});
    });

    test('G1 G2 G9 G23 sınırların altı ve üstü reddedilir', () async {
      final repository = await ihaleler(Hesap.kurum1);
      final no = benzersiz();
      for (final (kural, istek) in [
        ('G1', taslak(baslik: 'ab')),
        ('G1', taslak(baslik: '  ab  ')),
        ('G1', taslak(baslik: 'a' * 151)),
        ('G2', taslak(aciklama: 'a' * 9)),
        ('G2', taslak(aciklama: '${'a' * 9}   ')),
        ('G2', taslak(aciklama: 'a' * 2001)),
        ('G9', taslak(miktar: 0)),
        ('G9', taslak(miktar: -1)),
        ('G9', taslak(miktar: 1000001)),
        ('G23', taslak(baslik: 'Şart $no', sartlar: ['Geçerli şart.', 'ab'])),
        ('G23', taslak(baslik: 'Şart $no', sartlar: ['a' * 301])),
        ('G23', taslak(baslik: 'Şart $no', sartlar: List.filled(21, 'Şart.'))),
      ]) {
        await expectLater(
          repository.kaydet(await istek),
          throwsA(kuralHatasi(kural)),
        );
      }
      // Şartlardan biri hatalıysa ihale de yazılmamış olmalıdır.
      expect(await servis.from('ihale').count().eq('baslik', 'Şart $no'), 0);
    });

    test('G1 G2 G9 G23 sınır değerleri kabul edilir', () async {
      final no = benzersiz();
      for (final istek in [
        taslak(
          // Üç karakterlik başlık da benzersiz olmalı, temizlik başlığa göre yapılır.
          baslik: no.substring(no.length - 3),
          aciklama: 'a' * 10,
          miktar: 1,
          sartlar: ['abc'],
        ),
        taslak(
          baslik: no.padRight(150, 'ğ'),
          aciklama: 'ş' * 2000,
          miktar: 1000000,
          sartlar: List.filled(20, 'ç' * 300),
        ),
      ]) {
        final gonderilen = await istek;
        final id = await kaydet(gonderilen);
        final detay = await (await ihaleler(Hesap.kurum1)).detay(id);
        expect(detay.kayit.ihale.baslik, gonderilen.baslik);
        expect(detay.kayit.ihale.miktar, gonderilen.miktar);
        expect([
          for (final sart in detay.sartlar) sart.metin,
        ], gonderilen.sartlar);
      }
    });

    test('G4 G5 G8 G18 uygun olmayan tarihler reddedilir', () async {
      final repository = await ihaleler(Hesap.kurum1);
      for (final (kural, istek) in [
        ('G5', taslak(yayin: tarih(3), son: tarih(2))),
        ('G8', taslak(yayin: DateTime(1999, 12, 31))),
        ('G8', taslak(son: DateTime(2101, 1, 1))),
        ('G18', taslak(yayin: tarih(-1))),
      ]) {
        await expectLater(
          repository.kaydet(await istek),
          throwsA(kuralHatasi(kural)),
        );
      }

      // Uygulama boş tarih gönderemez, yine de sunucu kabul etmez.
      final tam = await taslak();
      for (final bos in ['p_yayin_tarihi', 'p_son_tarih']) {
        await reddedilir(
          (await giris(Hesap.kurum1)).rpc<String>(
            'ihale_kaydet',
            params: {
              'p_id': null,
              'p_baslik': tam.baslik,
              'p_aciklama': tam.aciklama,
              'p_kategori_id': tam.kategoriId,
              'p_urun_turu_id': tam.urunTuruId,
              'p_miktar': tam.miktar,
              'p_yayin_tarihi': gun(0),
              'p_son_tarih': gun(7),
              'p_sartlar': <String>[],
              bos: null,
            },
          ),
          'P0001',
          kural: 'G4',
        );
      }
    });

    test('G5 G8 aynı gün ve 2100 yılının son günü kabul edilir', () async {
      final ayniGun = await kaydet(
        await taslak(yayin: tarih(0), son: tarih(0)),
      );
      expect((await oku(ayniGun)).durum, IhaleDurumu.acik);
      final uzak = await kaydet(await taslak(son: DateTime(2100, 12, 31)));
      expect((await oku(uzak)).sonTarih, DateTime(2100, 12, 31));
    });

    test(
      'G3 G9 pasif kategori ve başka kategorinin ürünü reddedilir',
      () async {
        final repository = await ihaleler(Hesap.kurum1);
        final ilac = await urunTuru('Antibiyotik');
        await expectLater(
          repository.kaydet(await taslak(kategoriId: ilac.kategoriId)),
          throwsA(kuralHatasi('G9')),
        );
        await expectLater(
          repository.kaydet(await taslak(kategoriId: 32000)),
          throwsA(kuralHatasi('G3')),
        );

        final no = benzersiz();
        final kategori = await servis
            .from('kategori')
            .insert({'ad': 'Pasif $no', 'renk': '#0F6B70', 'aktif': false})
            .select('id')
            .single();
        final kategoriId = kategori['id'] as int;
        addTearDown(() async {
          await servis.from('urun_turu').delete().eq('kategori_id', kategoriId);
          await servis.from('kategori').delete().eq('id', kategoriId);
        });
        await servis.from('urun_turu').insert({
          'kategori_id': kategoriId,
          'ad': 'Ürün $no',
          'birim': 'adet',
        });
        await expectLater(
          repository.kaydet(await taslak(urun: 'Ürün $no')),
          throwsA(kuralHatasi('G3')),
        );
      },
    );
  });

  group('Durum', () {
    test('yayın günü ve son gün açık, ertesi gün kapalıdır', () async {
      final ihale = await ihaleAc(urun: 'Sedye');
      for (final (yayin, son, durum, kalan) in [
        (1, 5, IhaleDurumu.yakinda, 5),
        (0, 5, IhaleDurumu.acik, 5),
        (-5, 0, IhaleDurumu.acik, 0),
        (-5, -1, IhaleDurumu.kapali, -1),
      ]) {
        await tarihYaz(ihale, yayin, son);
        final okunan = await oku(ihale.id);
        expect(
          (okunan.durum, okunan.kalanGun),
          (durum, kalan),
          reason: 'yayın $yayin, son $son',
        );
      }
    });
  });

  group('Düzenleme ve silme', () {
    test('G18 yayınlanmamış ihale düzenlenir, şartları yenilenir', () async {
      final ilk = await taslak(
        yayin: tarih(2),
        sartlar: ['Birinci şart.', 'İkinci şart.'],
      );
      final id = await kaydet(ilk);
      final repository = await ihaleler(Hesap.kurum1);
      final yeni = await taslak(
        baslik: ilk.baslik,
        aciklama: 'Değişen açıklama.',
        miktar: 250,
        yayin: tarih(3),
        son: tarih(10),
        sartlar: ['İkinci şart.', 'Yeni şart.'],
      );
      expect(await repository.kaydet(yeni, id: id), id);

      final detay = await repository.detay(id);
      final ihale = detay.kayit.ihale;
      expect((ihale.aciklama, ihale.miktar), ('Değişen açıklama.', 250));
      expect((ihale.yayinTarihi, ihale.sonTarih), (tarih(3), tarih(10)));
      expect(
        [for (final sart in detay.sartlar) (sart.sira, sart.metin)],
        [(1, 'İkinci şart.'), (2, 'Yeni şart.')],
      );
    });

    test('G18 düzenlemede kategori ve ürün değişmez', () async {
      final ilk = await taslak(yayin: tarih(2));
      final id = await kaydet(ilk);
      await expectLater(
        (await ihaleler(Hesap.kurum1)).kaydet(
          await taslak(
            baslik: ilk.baslik,
            urun: 'Antibiyotik',
            yayin: tarih(2),
          ),
          id: id,
        ),
        throwsA(
          kuralHatasi(
            'G18',
            'Firmalara bildirim gittiği için kategori ve ürün değiştirilemez.',
          ),
        ),
      );
    });

    test('G18 açık ve kapalı ihale düzenlenemez, silinemez', () async {
      final ihale = await ihaleAc(urun: 'Sedye');
      final repository = await ihaleler(Hesap.kurum1);
      for (final (yayin, son) in [(0, 7), (-10, -1)]) {
        await tarihYaz(ihale, yayin, son);
        final once = await satir(ihale.id);
        await expectLater(
          repository.kaydet(
            await taslak(baslik: ihale.baslik, yayin: tarih(1)),
            id: ihale.id,
          ),
          throwsA(
            kuralHatasi(
              'G18',
              'İhale yalnızca yayın tarihi gelmeden düzenlenebilir.',
            ),
          ),
        );
        await expectLater(repository.sil(ihale.id), throwsA(yetkiHatasi));
        expect(await satir(ihale.id), once);
      }
    });

    test('G18 yayınlanmamış ihale silinir, sonra açılırsa söylenir', () async {
      final id = await kaydet(await taslak(yayin: tarih(1)));
      final repository = await ihaleler(Hesap.kurum1);
      await repository.sil(id);
      expect(await satir(id), isNull);
      await expectLater(
        repository.detay(id),
        throwsA(
          isA<KuralHatasi>().having(
            (h) => h.mesaj,
            'mesaj',
            'Bu ihale artık yok.',
          ),
        ),
      );
      await expectLater(
        repository.kaydet(await taslak(yayin: tarih(1)), id: id),
        throwsA(kuralHatasi('G18', 'Bu ihale artık yok.')),
      );
    });
  });

  group('İptal', () {
    test(
      'G19 yalnızca açık ihale, 10-500 karakter nedenle iptal edilir',
      () async {
        final repository = await ihaleler(Hesap.kurum1);
        final ihale = await ihaleAc(urun: 'Sedye');
        for (final (yayin, son) in [(1, 5), (-5, -1)]) {
          await tarihYaz(ihale, yayin, son);
          await expectLater(
            repository.iptalEt(ihale.id, neden: 'Bütçe değişti.'),
            throwsA(
              kuralHatasi('G19', 'Yalnızca açık ihale iptal edilebilir.'),
            ),
          );
        }

        await tarihYaz(ihale, 0, 5);
        for (final neden in ['a' * 9, '${'a' * 9}  ', 'a' * 501]) {
          await expectLater(
            repository.iptalEt(ihale.id, neden: neden),
            throwsA(kuralHatasi('G19')),
          );
        }
        expect((await oku(ihale.id)).durum, IhaleDurumu.acik);

        await repository.iptalEt(ihale.id, neden: 'a' * 500);
        final iptal = await oku(ihale.id, Hesap.firma1);
        expect(
          (iptal.durum, iptal.iptalNedeni),
          (IhaleDurumu.iptal, 'a' * 500),
        );
        await expectLater(
          repository.iptalEt(ihale.id, neden: 'İkinci kez iptal.'),
          throwsA(kuralHatasi('G19')),
        );

        final kisa = await ihaleAc(urun: 'Sedye');
        await repository.iptalEt(kisa.id, neden: 'a' * 10);
        expect((await oku(kisa.id)).iptalNedeni, 'a' * 10);
      },
    );
  });

  group('Yetki', () {
    for (final hesap in [
      Hesap.kurum2,
      Hesap.firma1,
      Hesap.yonetici,
      Hesap.denetci,
    ]) {
      test(
        '${hesap.name} başkasının ihalesini düzenleyemez, silemez, iptal edemez',
        () async {
          final ihale = await ihaleAc(urun: 'Sedye');
          final repository = await ihaleler(hesap);
          final degisen = await taslak(baslik: ihale.baslik, yayin: tarih(1));

          for (final yayin in [0, 1]) {
            await tarihYaz(ihale, yayin, 7);
            final once = await satir(ihale.id);
            for (final istek in [
              () => repository.kaydet(degisen, id: ihale.id),
              () => repository.sil(ihale.id),
              () => repository.iptalEt(ihale.id, neden: 'Yetkisiz iptal.'),
              () => repository.teklifSayisi(ihale.id), // G14
            ]) {
              await expectLater(istek(), throwsA(yetkiHatasi));
            }
            expect(await satir(ihale.id), once);
          }
        },
      );
    }

    for (final hesap in [Hesap.firma1, Hesap.yonetici, Hesap.denetci]) {
      test('${hesap.name} ihale açamaz', () async {
        await expectLater(
          (await ihaleler(hesap)).kaydet(await taslak()),
          throwsA(yetkiHatasi),
        );
      });
    }

    test(
      'G22 yazma yetkisi kapatılan kurum kendi ihalesine dokunamaz',
      () async {
        final ihale = await ihaleAc(urun: 'Sedye', yayin: 1);
        final once = await satir(ihale.id);
        final repository = await ihaleler(Hesap.kurum1);
        final degisen = await taslak(baslik: ihale.baslik, yayin: tarih(1));
        await yetkiyiKapat('kurum', 'ihale.yaz');

        for (final istek in [
          () => repository.kaydet(degisen),
          () => repository.kaydet(degisen, id: ihale.id),
          () => repository.sil(ihale.id),
          () => repository.iptalEt(ihale.id, neden: 'Yetkisiz iptal.'),
        ]) {
          await expectLater(istek(), throwsA(yetkiHatasi));
        }
        expect(await satir(ihale.id), once);
      },
    );
  });

  group('Arama', () {
    Future<List<String>> bul(
      String kelime, {
      IhaleDurumu? durum,
      int? kategoriId,
      int? sehirId,
      Hesap hesap = Hesap.firma1,
    }) async {
      final bulunan = await (await ihaleler(hesap)).ara((
        kelime: kelime,
        durum: durum,
        kategoriId: kategoriId,
        sehirId: sehirId,
      ));
      return [for (final ihale in bulunan) ihale.id];
    }

    test('G7 Türkçe büyük ve küçük harf aynı ihaleyi bulur', () async {
      final no = benzersiz();
      final id = await kaydet(
        await taslak(baslik: 'ılık İstanbul TANSİYON $no'),
      );
      for (final kelime in [
        'ILIK istanbul tansiyon $no',
        'ılık İSTANBUL TANSİYON $no',
        '  Tansiyon $no ',
      ]) {
        expect(await bul(kelime), contains(id), reason: kelime);
      }
      expect(await bul('ilik istanbul tansiyon $no'), isEmpty);
    });

    test('G7 başlık, kurum, ürün ve açıklamada aranır', () async {
      final no = benzersiz();
      final id = await kaydet(await taslak(aciklama: 'Açıklama metni $no'));
      expect(await bul('METNİ $no'), [id]);
      expect(await bul('örnek devlet'), contains(id));
      expect(await bul('SEDYE'), contains(id));
    });

    test('joker karakterler yazıldığı gibi aranır', () async {
      final no = benzersiz();
      final isaretli = await kaydet(
        await taslak(
          baslik:
              r'%50 _a_ \ '
              '$no',
        ),
      );
      await kaydet(await taslak(baslik: 'x50 bab / $no'));
      for (final (kelime, bulunur) in [
        (r'%50 _a_ \ ', true),
        (r'_a_ \ ', true),
        (r'\ ', true),
        ('50% ', false),
        ('___ / ', false),
        // `*` API'de joker sayılır ve kaçırılamaz, yine de başka metni bulmamalıdır.
        ('x*', false),
      ]) {
        expect(
          await bul('$kelime$no'),
          bulunur ? [isaretli] : isEmpty,
          reason: kelime,
        );
      }
    });

    test('F09 süzgeçler birlikte uygulanır', () async {
      final no = benzersiz();
      final sedye = await urunTuru('Sedye');
      final acik = await kaydet(await taslak(baslik: 'Süzgeç $no'));
      final yakinda = await kaydet(
        await taslak(baslik: 'Süzgeç $no', yayin: tarih(1)),
        kurum: Hesap.kurum2,
      );
      final ilac = await kaydet(
        await taslak(baslik: 'Süzgeç $no', urun: 'Antibiyotik'),
      );
      final kelime = 'süzgeç $no';

      expect(await bul(kelime), unorderedEquals([acik, yakinda, ilac]));
      expect(
        await bul(kelime, durum: IhaleDurumu.acik),
        unorderedEquals([acik, ilac]),
      );
      expect(await bul(kelime, durum: IhaleDurumu.kapali), isEmpty);
      expect(
        await bul(kelime, kategoriId: sedye.kategoriId),
        unorderedEquals([acik, yakinda]),
      );
      expect(await bul(kelime, sehirId: 34), [yakinda]);
      expect(
        await bul(
          kelime,
          durum: IhaleDurumu.acik,
          kategoriId: sedye.kategoriId,
          sehirId: 6,
        ),
        [acik],
      );
    });

    test(
      'F09 açık ihaleler yakın tarihten, kapalılar son bitenden başlar',
      () async {
        final no = benzersiz();
        final idler = <int, String>{};
        for (final son in [9, 3, 6]) {
          idler[son] = await kaydet(
            await taslak(baslik: 'Sıra $no', son: tarih(son)),
          );
        }
        expect(await bul('sıra $no', durum: IhaleDurumu.acik), [
          idler[3],
          idler[6],
          idler[9],
        ]);
        for (final MapEntry(key: son, value: id) in idler.entries) {
          await tarihYaz((id: id, baslik: ''), -20, son - 10);
        }
        expect(await bul('sıra $no', durum: IhaleDurumu.kapali), [
          idler[9],
          idler[6],
          idler[3],
        ]);
      },
    );

    test('F09 aynı tarihli 45 ihale sayfalarda bir kez görünür', () async {
      final no = benzersiz();
      final tur = await urunTuru('Sedye');
      final kurum = await kurulusId(Hesap.kurum1, 'kurum');
      addTearDown(() async {
        await servis.from('ihale').delete().eq('baslik', 'Sayfa $no');
        await servis
            .from('islem_kaydi')
            .delete()
            .like('aciklama', 'Sayfa $no%');
      });
      await servis.from('ihale').insert([
        for (var i = 0; i < 45; i++)
          {
            'kurum_id': kurum,
            'kategori_id': tur.kategoriId,
            'urun_turu_id': tur.id,
            'baslik': 'Sayfa $no',
            'aciklama': 'Sayfalama denemesi.',
            'miktar': 1,
            'yayin_tarihi': gun(0),
            'son_tarih': gun(5),
          },
      ]);

      final repository = await ihaleler(Hesap.firma1);
      final suzgec = (
        kelime: 'sayfa $no',
        durum: IhaleDurumu.acik,
        kategoriId: null,
        sehirId: null,
      );
      final sayfalar = [
        for (final atla in [0, 20, 40])
          await repository.ara(suzgec, atla: atla),
      ];
      expect([for (final sayfa in sayfalar) sayfa.length], [20, 20, 5]);
      expect({
        for (final sayfa in sayfalar)
          for (final ihale in sayfa) ihale.id,
      }, hasLength(45));
    });
  });

  group('Takip', () {
    test('F12 firma takip eder ve bırakır, başkası görmez', () async {
      final ihale = await ihaleAc(urun: 'Sedye');
      final firma = await ihaleler(Hesap.firma1);
      final profil = await profilId(Hesap.firma1);
      Future<List<String>> takip(IhaleRepository depo) async => [
        for (final ihale in await depo.takipEdilenler()) ihale.id,
      ];

      await firma.takipEt(ihale.id, profilId: profil);
      // Başka cihazdan da basılmış olabilir.
      await firma.takipEt(ihale.id, profilId: profil);
      expect((await oku(ihale.id, Hesap.firma1)).takipte, isTrue);
      expect(await takip(firma), contains(ihale.id));

      for (final hesap in [Hesap.firma2, Hesap.kurum1, Hesap.yonetici]) {
        expect((await oku(ihale.id, hesap)).takipte, isFalse);
        expect(await takip(await ihaleler(hesap)), isNot(contains(ihale.id)));
      }

      await firma.takibiBirak(ihale.id, profilId: profil);
      expect((await oku(ihale.id, Hesap.firma1)).takipte, isFalse);
      await expectLater(
        firma.takibiBirak(ihale.id, profilId: profil),
        throwsA(yetkiHatasi),
      );
    });

    test('başka firma adına takip edilemez, takibi kaldırılamaz', () async {
      final ihale = await ihaleAc(urun: 'Sedye');
      final profil = await profilId(Hesap.firma1);
      await (await ihaleler(Hesap.firma1)).takipEt(ihale.id, profilId: profil);
      final rakip = await ihaleler(Hesap.firma2);
      await expectLater(
        rakip.takibiBirak(ihale.id, profilId: profil),
        throwsA(yetkiHatasi),
      );
      await expectLater(
        rakip.takipEt((await ihaleAc(urun: 'Sedye')).id, profilId: profil),
        throwsA(yetkiHatasi),
      );
      expect((await oku(ihale.id, Hesap.firma1)).takipte, isTrue);
    });

    test('firma olmayan hesap takip edemez', () async {
      final ihale = await ihaleAc(urun: 'Sedye');
      for (final hesap in [Hesap.kurum2, Hesap.denetci, Hesap.yonetici]) {
        await expectLater(
          (await ihaleler(hesap))
              .takipEt(ihale.id, profilId: await profilId(hesap)),
          throwsA(yetkiHatasi),
          reason: hesap.name,
        );
      }
    });
  });

  group('Detaydaki sayılar', () {
    test('G14 teklif sayısını yalnızca ihalenin kurumu öğrenir', () async {
      final ihale = await ihaleAc();
      final kurum = await ihaleler(Hesap.kurum1);
      expect(await kurum.teklifSayisi(ihale.id), 0);
      await teklifVer(Hesap.firma1, ihale, 4800);
      await teklifVer(Hesap.firma2, ihale, 5200);
      expect(await kurum.teklifSayisi(ihale.id), 2);
      for (final hesap in [Hesap.firma1, Hesap.kurum2, Hesap.denetci]) {
        await expectLater(
          (await ihaleler(hesap)).teklifSayisi(ihale.id),
          throwsA(yetkiHatasi),
          reason: hesap.name,
        );
      }
    });

    test('G16 firma kendi sonucunu, kurum ve denetçi seçimi görür', () async {
      final ihale = await ihaleAc();
      final kazanan = await teklifVer(Hesap.firma1, ihale, 4800);
      await teklifVer(Hesap.firma2, ihale, 5200);

      Future<TeklifSonucu?> sonucu(Hesap firma) async {
        final id = await kurulusId(firma, 'firma');
        final sonuclar = await (await ihaleler(firma))
            .tekliflerininSonuclari(id, ihaleId: ihale.id);
        return sonuclar[ihale.id];
      }

      Future<bool> secildi(Hesap hesap) async =>
          (await (await ihaleler(hesap)).detay(ihale.id)).kayit.sonucSecildi;

      expect(await sonucu(Hesap.firma1), TeklifSonucu.bekliyor);
      expect(await sonucu(Hesap.firma3), isNull);
      await kapat(ihale);
      expect(await secildi(Hesap.kurum1), isFalse);

      await (await giris(Hesap.kurum1)).rpc<void>(
        'kazanan_sec',
        params: {
          'p_ihale_id': ihale.id,
          'p_teklif_id': kazanan,
          'p_gerekce': 'En uygun fiyatı verdi.',
        },
      );
      expect(await sonucu(Hesap.firma1), TeklifSonucu.kazandi);
      expect(await sonucu(Hesap.firma2), TeklifSonucu.kaybetti);
      expect(await secildi(Hesap.kurum1), isTrue);
      expect(await secildi(Hesap.denetci), isTrue);
      expect(await secildi(Hesap.firma1), isFalse);

      final kayit = (await (await ihaleler(Hesap.kurum1)).kurumunIhaleleri(
        await kurulusId(Hesap.kurum1, 'kurum'),
      )).singleWhere((kayit) => kayit.ihale.id == ihale.id);
      expect(kayit.sonucSecildi, isTrue);
    });

    test('G14 rakibin teklif verdiği ihaleler öğrenilemez', () async {
      final ihale = await ihaleAc();
      await teklifVer(Hesap.firma1, ihale, 4800);
      final rakibinGordugu = await (await ihaleler(Hesap.firma2))
          .tekliflerininSonuclari(await kurulusId(Hesap.firma1, 'firma'));
      expect(rakibinGordugu, isEmpty);
    });

    test('soru sayısını ihaleyi gören herkes okur', () async {
      final ihale = await ihaleAc();
      await (await giris(Hesap.firma1)).rpc<String>(
        'soru_sor',
        params: {'p_ihale_id': ihale.id, 'p_soru': 'Teslim yeri neresi?'},
      );
      for (final hesap in [Hesap.kurum1, Hesap.firma2, Hesap.denetci]) {
        expect(await (await ihaleler(hesap)).soruSayisi(ihale.id), 1);
      }
    });
  });

  test(
    'E15 kurum kendi ihalelerinin tamamını, yalnızca kendininkileri alır',
    () async {
      final id = await kurulusId(Hesap.kurum1, 'kurum');
      final benim = await ihaleAc(urun: 'Sedye');
      final baskasinin = await ihaleAc(kurum: Hesap.kurum2, urun: 'Sedye');
      final kayitlar = await (await ihaleler(Hesap.kurum1))
          .kurumunIhaleleri(id);
      final idler = [for (final kayit in kayitlar) kayit.ihale.id];
      expect(idler, contains(benim.id));
      expect(idler, isNot(contains(baskasinin.id)));
      expect(
        idler,
        hasLength(await servis.from('ihale').count().eq('kurum_id', id)),
      );
    },
  );
}
