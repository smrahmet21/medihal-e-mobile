@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/islem_kaydi.dart';
import 'package:medihale_mobil/models/rapor.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/repositories/ihale_repository.dart';
import 'package:medihale_mobil/repositories/katalog_repository.dart';
import 'package:medihale_mobil/repositories/kayit_repository.dart';
import 'package:medihale_mobil/repositories/kullanici_repository.dart';
import 'package:medihale_mobil/repositories/rapor_repository.dart';
import 'package:medihale_mobil/repositories/rol_repository.dart';
import 'package:medihale_mobil/repositories/soru_repository.dart';
import 'package:medihale_mobil/repositories/teklif_repository.dart';
import 'package:supabase/supabase.dart';

import '../destek/dokuman.dart' as dokuman;
import 'ortak.dart';

/// Ana sayfa sayıları, rapor ve işlem kayıtları uygulamanın kendi repository koduyla denenir.
/// Açık ihalenin teklifinin bu sayılardan anlaşılmadığı gizlilik_test.dart dosyasındadır.
void main() {
  ortamiHazirla();

  Future<RaporRepository> raporlar(Hesap hesap) async =>
      RaporRepository(await giris(hesap));

  Future<void> kazananSec(DenemeIhalesi ihale, String teklifId) async =>
      (await giris(Hesap.kurum1)).rpc<void>(
        'kazanan_sec',
        params: {
          'p_ihale_id': ihale.id,
          'p_teklif_id': teklifId,
          'p_gerekce': 'En uygun koşulları sundu.',
        },
      );

  group('ana sayfa sayıları', () {
    const roller = {
      Hesap.kurum1: Rol.kurum,
      Hesap.firma1: Rol.firma,
      Hesap.yonetici: Rol.yonetici,
      Hesap.denetci: Rol.denetci,
    };

    test('her rol yalnızca dokümandaki alanları alır', () async {
      for (final MapEntry(key: hesap, value: rol) in roller.entries) {
        final ozet = await (await raporlar(hesap)).anaSayfa();
        expect(ozet.alanlar, dokuman.ozetAlanlari()[rol], reason: rol.ad);
      }
    });

    /// [islem] sırasında değişen sayılar, `acik_ihale: 1` gibi. Değişmeyen yazılmaz.
    Future<Map<String, int>> degisen(
      Hesap hesap,
      Future<void> Function() islem,
    ) async {
      final depo = await raporlar(hesap);
      final once = await depo.anaSayfa();
      await islem();
      final sonra = await depo.anaSayfa();
      return {
        for (final alan in sonra.alanlar)
          if (sonra[alan] != once[alan]) alan: sonra[alan] - once[alan],
      };
    }

    test('kurum: ihale açılır, soru gelir, kapanır, sonuçlanır', () async {
      late DenemeIhalesi ihale;
      late String teklifId;
      expect(await degisen(Hesap.kurum1, () async => ihale = await ihaleAc()), {
        'acik_ihale': 1,
      });
      final soru = SoruRepository(await giris(Hesap.firma1));
      expect(
        await degisen(
          Hesap.kurum1,
          () => soru.sor(ihale.id, 'Teslimat tek seferde mi?'),
        ),
        {'yanitsiz_soru': 1},
      );
      teklifId = await teklifVer(Hesap.firma1, ihale, 5000);
      expect(await degisen(Hesap.kurum1, () => kapat(ihale)), {
        'acik_ihale': -1,
        'yanitsiz_soru': -1,
        'sonuc_bekleyen': 1,
      });
      expect(await degisen(Hesap.kurum1, () => kazananSec(ihale, teklifId)), {
        'sonuc_bekleyen': -1,
      });
    });

    test('kurum başka kurumun sayılarını almaz', () async {
      expect(
        await degisen(Hesap.kurum2, () async {
          final ihale = await ihaleAc();
          await ihaleAc(yayin: 1);
          await kapat(ihale);
          await ihaleAc();
        }),
        isEmpty,
      );
    });

    test('firma: alanında açılır, teklif verir, kazanır', () async {
      late DenemeIhalesi ihale;
      late String teklifId;
      expect(await degisen(Hesap.firma1, () async => ihale = await ihaleAc()), {
        'alanimda_acik': 1,
      });
      expect(
        await degisen(Hesap.firma1, () async => ihaleAc(urun: 'Sedye')),
        isEmpty,
        reason: 'alanında ürünü yok',
      );
      expect(
        await degisen(
          Hesap.firma1,
          () async => teklifId = await teklifVer(Hesap.firma1, ihale, 5000),
        ),
        {'alanimda_acik': -1, 'bekleyen_teklif': 1},
      );
      await kapat(ihale);
      expect(await degisen(Hesap.firma1, () => kazananSec(ihale, teklifId)), {
        'bekleyen_teklif': -1,
        'kazanilan': 1,
      });
    });

    test('firma: takip ettiği ihale son 3 günde sayılır', () async {
      final ihale = await ihaleAc(son: 4);
      final firma = await giris(Hesap.firma2);
      final takip = IhaleRepository(firma);
      expect(
        await degisen(
          Hesap.firma2,
          () => takip.takipEt(ihale.id, profilId: firma.auth.currentUser!.id),
        ),
        isEmpty,
        reason: '4 gün var',
      );
      expect(await degisen(Hesap.firma2, () => tarihYaz(ihale, 0, 3)), {
        'takip_son_3_gun': 1,
      });
    });

    test('denetçi ve yönetici: bekleyen hesap, kapanan ihale', () async {
      expect(await degisen(Hesap.yonetici, () async => hesapAc('firma')), {
        'onay_bekleyen': 1,
      });
      late DenemeIhalesi ihale;
      expect(
        await degisen(Hesap.denetci, () async => ihale = await ihaleAc()),
        {'acik_ihale': 1, 'bugunku_kayit': 1},
      );
      expect(await degisen(Hesap.denetci, () => kapat(ihale)), {
        'acik_ihale': -1,
        'son_30_gunde_kapanan': 1,
        'sonuc_bekleyen': 1,
        // Tarihin değiştirilmesi de kaydedilir.
        'bugunku_kayit': 1,
      });
    });

    test('G20 onaysız hesap sayı alamaz', () async {
      final hesap = await hesapAc('firma');
      await expectLater(
        RaporRepository(hesap.istemci).anaSayfa(),
        throwsA(yetkiHatasi),
      );
    });
  });

  group('F21 rapor', () {
    // Başka hiçbir testin kullanmadığı aylar, sonuç bu yüzden kesindir.
    final ilkGun = DateTime(2001, 1, 15);
    final sonGun = DateTime(2001, 3, 20);

    Future<void> tarih(DenemeIhalesi ihale, String yayin, String son) => servis
        .from('ihale')
        .update({'yayin_tarihi': yayin, 'son_tarih': son})
        .eq('id', ihale.id);

    test('bilinen ihalelerin sayıları doğru çıkar', () async {
      final sonuclanan = await ihaleAc();
      final kazanan = await teklifVer(Hesap.firma1, sonuclanan, 5000);
      await teklifVer(Hesap.firma2, sonuclanan, 6000);
      final tekliflenen = await ihaleAc();
      await teklifVer(Hesap.firma1, tekliflenen, 5000);
      final teklifsiz = await ihaleAc(urun: 'Sedye');
      final iptal = await ihaleAc();
      await teklifVer(Hesap.firma1, iptal, 5000);
      final donemDisi = await ihaleAc();

      // Dönemin ilk ve son günü dahildir.
      await tarih(sonuclanan, '2001-01-01', '2001-01-15');
      await kazananSec(sonuclanan, kazanan);
      await tarih(tekliflenen, '2001-01-01', '2001-03-20');
      await tarih(teklifsiz, '2001-01-01', '2001-03-01');
      await tarih(iptal, '2001-01-01', '2001-03-02');
      await servis
          .from('ihale')
          .update({
            'iptal_tarihi': '2001-02-01T00:00:00Z',
            'iptal_nedeni': 'Deneme için iptal edildi.',
          })
          .eq('id', iptal.id);
      await tarih(donemDisi, '2001-01-01', '2001-03-21');

      for (final hesap in [Hesap.denetci, Hesap.yonetici]) {
        final rapor = await (await raporlar(hesap)).aralik(ilkGun, sonGun);
        expect(rapor.toplamIhale, 4);
        expect(rapor.durumaGore, {
          IhaleDurumu.yakinda: 0,
          IhaleDurumu.acik: 0,
          IhaleDurumu.kapali: 3,
          IhaleDurumu.iptal: 1,
        });
        expect([for (final k in rapor.kategoriyeGore) k.sayi], [3, 1]);
        expect(rapor.ayaGore, [
          (ay: DateTime(2001), sayi: 1),
          (ay: DateTime(2001, 2), sayi: 0),
          (ay: DateTime(2001, 3), sayi: 3),
        ]);
        expect((rapor.kapananIhale, rapor.sonuclananIhale), (3, 1));
        expect(rapor.sonuclanmaYuzdesi, 33);
        // G14, G19: iptal edilenin teklifi girmez, (2 + 1 + 0) / 3.
        expect(rapor.ortalamaTeklifSayisi, 1);
      }
    });

    test('G14 açık ihale sayılır, teklifi ortalamaya girmez', () async {
      final ihale = await ihaleAc();
      await teklifVer(Hesap.firma1, ihale, 5000);
      await tarih(ihale, '2001-01-01', '2100-12-31');
      final rapor = await (await raporlar(Hesap.denetci))
          .aralik(DateTime(2100, 12, 31), DateTime(2100, 12, 31));
      expect(rapor.durumaGore[IhaleDurumu.acik], rapor.toplamIhale);
      expect(rapor.toplamIhale, greaterThan(0));
      expect(rapor.ortalamaTeklifSayisi, isNull);
      expect(rapor.sonuclanmaYuzdesi, isNull);
    });

    test('dönem sunucunun bugününde biter', () async {
      final depo = await raporlar(Hesap.denetci);
      final once = (await depo.rapor(RaporDonemi.son30Gun))!;
      final bugun = await ihaleAc(son: 0);
      await ihaleAc(son: 1);
      final sonra = (await depo.rapor(RaporDonemi.son30Gun))!;
      expect(sonra.toplamIhale, once.toplamIhale + 1, reason: bugun.baslik);
    });

    test('ters tarih reddedilir, kurum ve firma çağıramaz', () async {
      await expectLater(
        (await raporlar(Hesap.denetci)).aralik(sonGun, ilkGun),
        throwsA(kuralHatasi('F21', 'Başlangıç tarihi bitişten sonra olamaz.')),
      );
      for (final hesap in [Hesap.kurum1, Hesap.firma1]) {
        await expectLater(
          (await raporlar(hesap)).aralik(ilkGun, sonGun),
          throwsA(yetkiHatasi),
          reason: hesap.name,
        );
      }
    });
  });

  group('F22 işlem kayıtları', () {
    Future<List<IslemKaydi>> oku(
      Hesap hesap,
      KayitSuzgeci suzgec, {
      int atla = 0,
    }) async =>
        KayitRepository(await giris(hesap)).kayitlar(suzgec, atla: atla);

    /// Başka hiçbir testin yazmadığı günlere kayıt koyar.
    Future<void> koy(List<(String zaman, String islem)> kayitlar) async {
      final yazilan = await servis
          .from('islem_kaydi')
          .insert([
            for (final (zaman, islem) in kayitlar)
              {
                'yapan_adi': 'Deneme Kişisi',
                'islem': islem,
                'aciklama': zaman,
                'zaman': zaman,
              },
          ])
          .select('id');
      addTearDown(
        () => servis.from('islem_kaydi').delete().inFilter('id', [
          for (final satir in yazilan) satir['id'] as String,
        ]),
      );
    }

    test('gün süzgeci Türkiye saatiyle çalışır, iki uç dahildir', () async {
      await koy([
        ('2001-05-01T20:59:59Z', 'ihale.ekle'), // 1 Mayıs 23.59
        ('2001-05-01T21:00:00Z', 'ihale.ekle'), // 2 Mayıs 00.00
        ('2001-05-03T20:59:59Z', 'hesap.onayla'), // 3 Mayıs 23.59
        ('2001-05-03T21:00:00Z', 'ihale.ekle'), // 4 Mayıs 00.00
      ]);
      Future<List<String>> zamanlar(String? islem) async => [
        for (final kayit in await oku(Hesap.denetci, (
          islem: islem,
          ilkGun: DateTime(2001, 5, 2),
          sonGun: DateTime(2001, 5, 3),
        )))
          kayit.aciklama,
      ];
      expect(await zamanlar(null), [
        '2001-05-03T20:59:59Z',
        '2001-05-01T21:00:00Z',
      ]);
      expect(await zamanlar('hesap.onayla'), ['2001-05-03T20:59:59Z']);
    });

    test('aynı anda yazılan 45 kayıt sayfalarda bir kez görünür', () async {
      await koy([
        for (var i = 0; i < 45; i++) ('2001-06-01T09:00:00Z', 'ihale.ekle'),
      ]);
      final suzgec = (
        islem: null,
        ilkGun: DateTime(2001, 6),
        sonGun: DateTime(2001, 6),
      );
      final ilk = await oku(Hesap.yonetici, suzgec);
      final ikinci = await oku(Hesap.yonetici, suzgec, atla: ilk.length);
      expect((ilk.length, ikinci.length), (KayitRepository.sayfaBoyu, 15));
      expect({
        for (final kayit in [...ilk, ...ikinci]) kayit.id,
      }, hasLength(45));
    });

    test(
      'G26 dokümandaki her işlem yapanın adıyla, fiyatsız yazılır',
      () async {
        const fiyat = 7319;
        final sonKayit = await servis
            .from('islem_kaydi')
            .select('zaman')
            .order('zaman', ascending: false)
            .limit(1)
            .single();
        PostgrestFilterBuilder<T> buTestinkiler<T>(
          PostgrestFilterBuilder<T> sorgu,
        ) => sorgu.gt('zaman', sonKayit['zaman'] as String);
        addTearDown(() => buTestinkiler(servis.from('islem_kaydi').delete()));

        // İhale ve teklif
        final ihaleler = IhaleRepository(await giris(Hesap.kurum1));
        final yakinda = await ihaleAc(yayin: 1);
        final detay = (await ihaleler.detay(yakinda.id)).kayit.ihale;
        await ihaleler.kaydet((
          baslik: detay.baslik,
          aciklama: 'Değişen açıklama metni.',
          kategoriId: detay.kategoriId,
          urunTuruId: detay.urunTuruId,
          miktar: detay.miktar,
          yayinTarihi: detay.yayinTarihi,
          sonTarih: detay.sonTarih,
          sartlar: [],
        ), id: yakinda.id);
        await ihaleler.sil(yakinda.id);
        final iptal = await ihaleAc();
        await ihaleler.iptalEt(iptal.id, neden: 'İhtiyaç ortadan kalktı.');

        final ihale = await ihaleAc();
        final teklifler = TeklifRepository(await giris(Hesap.firma1));
        await teklifVer(Hesap.firma1, ihale, fiyat);
        await teklifVer(Hesap.firma1, ihale, fiyat + 1);
        await teklifler.geriCek(ihale.id);
        final teklifId = await teklifVer(Hesap.firma1, ihale, fiyat);
        await kapat(ihale);
        await kazananSec(ihale, teklifId);

        // Hesap, rol ve katalog
        final yonetici = await giris(Hesap.yonetici);
        final hesap = await hesapAc('denetci');
        final kullanicilar = KullaniciRepository(yonetici);
        await kullanicilar.durumDegistir(hesap.id, HesapDurumu.onayli);
        await kullanicilar.durumDegistir(
          hesap.id,
          HesapDurumu.askida,
          neden: 'Deneme nedeni',
        );
        await kullanicilar.durumDegistir(hesap.id, HesapDurumu.onayli);
        final roller = RolRepository(yonetici);
        await roller.rolDegistir(hesap.id, Rol.yonetici);
        addTearDown(
          () => servis.from('rol_yetki').upsert({
            'rol_kodu': 'denetci',
            'yetki_kodu': Yetki.raporOku,
          }),
        );
        for (final acik in [false, true]) {
          await roller.yetkiDegistir(Rol.denetci, Yetki.raporOku, acik: acik);
        }
        final katalog = KatalogRepository(yonetici);
        final ad = 'Deneme ${DateTime.now().microsecondsSinceEpoch}';
        addTearDown(() => servis.from('kategori').delete().eq('ad', ad));
        await katalog.kategoriKaydet(ad: ad, renk: '#1F5A9C');
        final kategori = (await katalog.kategoriler()).singleWhere(
          (k) => k.ad == ad,
        );
        await katalog.kategoriAktifligi(kategori.id, aktif: false);
        addTearDown(
          () =>
              servis.from('urun_turu').delete().eq('kategori_id', kategori.id),
        );
        await katalog.urunTuruKaydet(
          kategoriId: kategori.id,
          ad: 'Röntgen filmi',
          birim: 'kutu',
        );
        final tur = (await katalog.urunTurleri()).singleWhere(
          (t) => t.kategoriId == kategori.id,
        );
        await katalog.urunTuruAktifligi(tur.id, aktif: false);

        final kayitlar = await buTestinkiler(
          servis.from('islem_kaydi').select('islem, yapan_adi, aciklama'),
        );
        final profiller = await servis
            .from('profil')
            .select('eposta, ad_soyad');
        String adi(Hesap hesap) =>
            profiller.singleWhere(
                  (p) => p['eposta'] == hesap.eposta,
                )['ad_soyad']
                as String;
        final yapanlar = <String, Set<String>>{};
        for (final kayit in kayitlar) {
          // Tarihi test değiştirir, onu uygulama yapmaz.
          if (kayit['yapan_adi'] == 'Sistem') continue;
          (yapanlar[kayit['islem'] as String] ??= {}).add(
            kayit['yapan_adi'] as String,
          );
        }
        expect(yapanlar, {
          for (final kod in dokuman.islemKodlari())
            kod: {
              adi(switch (kod.split('.').first) {
                'ihale' || 'kazanan' => Hesap.kurum1,
                'teklif' => Hesap.firma1,
                _ => Hesap.yonetici,
              }),
            },
        });

        for (final kayit in kayitlar) {
          final metin = [ihale, iptal, yakinda].fold(
            kayit['aciklama'] as String,
            (metin, i) => metin.replaceAll(i.baslik, ''),
          );
          for (final tutar in ['7319', '7320', '73,19', '73.19', '73,2']) {
            expect(metin, isNot(contains(tutar)));
          }
        }
      },
    );

    test('kurum ve firmaya kayıt gelmez', () async {
      await ihaleAc();
      expect(await oku(Hesap.denetci, bosKayitSuzgeci), isNotEmpty);
      for (final hesap in [Hesap.kurum1, Hesap.firma1]) {
        expect(await oku(hesap, bosKayitSuzgeci), isEmpty, reason: hesap.name);
      }
    });

    test('hiçbir rol kaydı değiştiremez ve silemez', () async {
      await ihaleAc();
      final kayit = (await oku(Hesap.yonetici, bosKayitSuzgeci)).first;
      for (final hesap in [Hesap.yonetici, Hesap.denetci]) {
        final tablo = (await giris(hesap)).from('islem_kaydi');
        await yetkisiz(tablo.delete().eq('id', kayit.id));
        await yetkisiz(
          tablo.update({'aciklama': 'Değişti'}).eq('id', kayit.id),
        );
      }
      final sonra = (await oku(Hesap.yonetici, bosKayitSuzgeci)).first;
      expect((sonra.id, sonra.aciklama), (kayit.id, kayit.aciklama));
    });
  });
}
