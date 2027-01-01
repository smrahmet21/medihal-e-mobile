@Tags(['backend'])
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase/supabase.dart';

import 'ortak.dart';

/// Kayıt ve bildirim metinlerinde aranabilsin diye başka yerde geçmeyecek bir fiyat.
const _fiyat = 7319;

/// docs/02 "Kim neyi görür?" tablosunun her hücresi burada denenir. Aralık satırı
/// aralik_test.dart, kurumun ve denetçinin gördüğü sonuç kazanan_test.dart dosyasındadır.
void main() {
  ortamiHazirla();

  test('ihaleyi ve şartlarını her rol görür', () async {
    final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
    for (final hesap in Hesap.values) {
      final satir = await (await giris(hesap))
          .from('ihale_ozeti')
          .select('baslik, ihale_sarti(metin)')
          .eq('id', ihale.id)
          .single();
      expect(satir, {
        'baslik': ihale.baslik,
        'ihale_sarti': [
          {'metin': 'Steril olmalı.'},
        ],
      }, reason: hesap.name);
    }
  });

  group('Firma', () {
    test('G14 rakip firma teklifi hiçbir durumda göremez', () async {
      final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
      final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
      final rakip = await giris(Hesap.firma2);

      await _goremez(rakip, ihale, teklifId);
      await kapat(ihale);
      await _goremez(rakip, ihale, teklifId);
    });

    test('G14 teklif veren rakip de yalnızca kendi teklifini görür', () async {
      final ihale = await ihaleAc();
      await teklifVer(Hesap.firma1, ihale, _fiyat);
      final kendiTeklifi = await teklifVer(Hesap.firma2, ihale, 5000);
      await kapat(ihale);

      final rakip = await giris(Hesap.firma2);
      for (final tablo in ['teklif', 'teklif_ozeti']) {
        final satirlar = await rakip
            .from(tablo)
            .select('id')
            .eq('ihale_id', ihale.id);
        expect(satirlar, [
          {'id': kendiTeklifi},
        ], reason: tablo);
      }
    });

    test(
      'G13 ikinci gönderim yeni teklif açmaz, sahibi son halini görür',
      () async {
        final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
        final ilk = await teklifVer(Hesap.firma1, ihale, 5000);
        final ikinci = await teklifVer(Hesap.firma1, ihale, _fiyat);
        expect(ikinci, ilk);

        final firma = await giris(Hesap.firma1);
        final satirlar = await firma
            .from('teklif_ozeti')
            .select('birim_fiyat_kurus, toplam_kurus, firma_adi, ihale_durumu')
            .eq('ihale_id', ihale.id);
        expect(satirlar, [
          {
            'birim_fiyat_kurus': _fiyat,
            'toplam_kurus': _fiyat * 100,
            'firma_adi': 'Örnek Medikal',
            'ihale_durumu': 'acik',
          },
        ]);
        await _gorur(firma, ihale, ilk);
      },
    );

    test(
      'G14 G15 teklif sayısını ihalenin kurumundan başkası öğrenemez',
      () async {
        final ihale = await ihaleAc();
        await teklifVer(Hesap.firma1, ihale, _fiyat);

        for (final hesap in Hesap.values.where((h) => h != Hesap.kurum1)) {
          final istemci = await giris(hesap);
          await yetkisiz(_teklifSayisi(istemci, ihale));
        }
        expect(await _teklifSayisi(await giris(Hesap.kurum1), ihale), 1);
      },
    );

    test('G16 her firma yalnızca kendi sonucunu öğrenir', () async {
      final ihale = await ihaleAc();
      final kazanan = await teklifVer(Hesap.firma1, ihale, _fiyat);
      await teklifVer(Hesap.firma2, ihale, 9000);
      await kapat(ihale);
      await _kazananSec(ihale, kazanan);

      for (final (hesap, sonuc, metin) in [
        (Hesap.firma1, 'kazandi', '${ihale.baslik}: teklifiniz kazandı.'),
        (
          Hesap.firma2,
          'kaybetti',
          '${ihale.baslik}: bu ihaleyi kazanamadınız.',
        ),
      ]) {
        final firma = await giris(hesap);
        final teklifler = await firma
            .from('teklif')
            .select('sonuc')
            .eq('ihale_id', ihale.id);
        expect(teklifler, [
          {'sonuc': sonuc},
        ]);
        expect(await firma.from('ihale_sonucu').select(), isEmpty);
        final bildirimler = await firma
            .from('bildirim')
            .select('metin')
            .eq('ihale_id', ihale.id)
            .eq('tur', 'sonuc');
        expect(bildirimler, [
          {'metin': metin},
        ]);
      }
    });
  });

  group('Kurum', () {
    test(
      'G15 açık ihalede yalnızca sayıyı, kapanınca teklifleri görür',
      () async {
        final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
        final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
        final kurum = await giris(Hesap.kurum1);

        await _goremez(kurum, ihale, teklifId);
        expect(await _teklifSayisi(kurum, ihale), 1);

        // Son gün dahildir: bugün biten ihale hâlâ açıktır.
        await tarihYaz(ihale, -10, 0);
        await _goremez(kurum, ihale, teklifId);

        await kapat(ihale);
        await _gorur(kurum, ihale, teklifId);
      },
    );

    test(
      'G15 başka kurumun ihalesindeki teklifi hiçbir durumda göremez',
      () async {
        final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
        final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
        final baskaKurum = await giris(Hesap.kurum2);

        await _goremez(baskaKurum, ihale, teklifId);
        await kapat(ihale);
        await _goremez(baskaKurum, ihale, teklifId);

        await _kazananSec(ihale, teklifId);
        final sonuclar = await baskaKurum
            .from('ihale_sonucu')
            .select()
            .eq('ihale_id', ihale.id);
        expect(sonuclar, isEmpty);
      },
    );

    test('G19 iptal edilen ihalenin teklifleri kimseye açılmaz', () async {
      final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
      final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
      final kurum = await giris(Hesap.kurum1);
      await kurum.rpc<void>(
        'ihale_iptal',
        params: {
          'p_ihale_id': ihale.id,
          'p_neden': 'İhtiyaç ortadan kalktığı için iptal edildi.',
        },
      );
      // Son tarih geçince de açılmamalı.
      await kapat(ihale);

      for (final hesap in Hesap.values.where((h) => h != Hesap.firma1)) {
        await _goremez(await giris(hesap), ihale, teklifId);
      }
      await _gorur(await giris(Hesap.firma1), ihale, teklifId);
      // Kurum iptalden sonra da yalnızca kaç teklif verildiğini öğrenir.
      expect(await _teklifSayisi(kurum, ihale), 1);
    });
  });

  group('Denetçi ve yönetici', () {
    test('G25 denetçi teklifi yalnızca ihale kapanınca görür', () async {
      final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
      final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
      final denetci = await giris(Hesap.denetci);

      await _goremez(denetci, ihale, teklifId);
      await kapat(ihale);
      await _gorur(denetci, ihale, teklifId);
      await yetkisiz(
        denetci.rpc<void>(
          'kazanan_sec',
          params: {
            'p_ihale_id': ihale.id,
            'p_teklif_id': teklifId,
            'p_gerekce': 'Denetçi seçim yapamaz.',
          },
        ),
      );
    });

    test('G25 yönetici kapanmış ihalede de teklif göremez', () async {
      final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
      final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
      await kapat(ihale);
      await _kazananSec(ihale, teklifId);

      final yonetici = await giris(Hesap.yonetici);
      await _goremez(yonetici, ihale, teklifId);
      expect(await yonetici.from('ihale_sonucu').select(), isEmpty);
    });

    test('G22 G25 teklif.incele yöneticiye verilemez, tabloya yazılsa da '
        'teklif görünmez', () async {
      final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
      final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
      await kapat(ihale);
      final yonetici = await giris(Hesap.yonetici);

      await reddedilir(
        yonetici.rpc<void>(
          'rol_yetkisi_degistir',
          params: {
            'p_rol': 'yonetici',
            'p_yetki': 'teklif.incele',
            'p_acik': true,
          },
        ),
        'P0001',
        kural: 'G22',
      );

      const satir = {'rol_kodu': 'yonetici', 'yetki_kodu': 'teklif.incele'};
      addTearDown(() => servis.from('rol_yetki').delete().match(satir));
      await servis.from('rol_yetki').insert(satir);
      await _goremez(yonetici, ihale, teklifId);
    });
  });

  test(
    'G14 G22 teklif.incele firmaya elle yazılsa da rakip teklif görünmez',
    () async {
      final ihale = await ihaleAc(sartlar: ['Steril olmalı.']);
      final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
      await kapat(ihale);
      await _kazananSec(ihale, teklifId);

      const satir = {'rol_kodu': 'firma', 'yetki_kodu': 'teklif.incele'};
      addTearDown(() => servis.from('rol_yetki').delete().match(satir));
      await servis.from('rol_yetki').insert(satir);

      final rakip = await giris(Hesap.firma2);
      await _goremez(rakip, ihale, teklifId);
      expect(await rakip.from('ihale_sonucu').select(), isEmpty);
      await yetkisiz(_teklifSayisi(rakip, ihale));
    },
  );

  group('Dolaylı yollar', () {
    test('G16 teklif vermeyen firma sonuçtan haberdar olmaz', () async {
      final ihale = await ihaleAc();
      final kazanan = await teklifVer(Hesap.firma1, ihale, _fiyat);
      await kapat(ihale);
      await _kazananSec(ihale, kazanan);

      final firma = await giris(Hesap.firma3);
      await _goremez(firma, ihale, kazanan);
      expect(await firma.from('ihale_sonucu').select(), isEmpty);
      final ozet = await firma
          .from('ihale_ozeti')
          .select()
          .eq('id', ihale.id)
          .single();
      expect(ozet.keys.where((ad) => ad.contains('sonuc')), isEmpty);
      final bildirimler = await firma
          .from('bildirim')
          .select('tur')
          .eq('ihale_id', ihale.id);
      expect(bildirimler, isNot(contains({'tur': 'sonuc'})));
    });

    test('G16 başkasının sonuç bildirimi okunamaz', () async {
      final ihale = await ihaleAc();
      final kazanan = await teklifVer(Hesap.firma1, ihale, _fiyat);
      await teklifVer(Hesap.firma2, ihale, 9000);
      await kapat(ihale);
      await _kazananSec(ihale, kazanan);

      for (final hesap in Hesap.values) {
        final istemci = await giris(hesap);
        final sahipler = await istemci
            .from('bildirim')
            .select('profil_id')
            .eq('ihale_id', ihale.id)
            .eq('tur', 'sonuc');
        final bekleniyor = hesap == Hesap.firma1 || hesap == Hesap.firma2;
        expect(sahipler, [
          if (bekleniyor) {'profil_id': istemci.auth.currentUser!.id},
        ], reason: hesap.name);
      }
    });

    test('G14 rakibin ürünü silinmek istenince teklifte kullanıldığı '
        'anlaşılmaz', () async {
      final ihale = await ihaleAc();
      await teklifVer(Hesap.firma1, ihale, _fiyat);
      final kullanilan = await servis
          .from('teklif')
          .select('urun_id')
          .eq('ihale_id', ihale.id)
          .single();
      for (final hesap in Hesap.values.where((h) => h != Hesap.firma1)) {
        final istemci = await giris(hesap);
        // Kısıt hatası gelseydi ürünün bir teklifte kullanıldığı öğrenilirdi.
        Object? yanit;
        try {
          yanit = await istemci
              .from('urun')
              .delete()
              .eq('id', kullanilan['urun_id'] as String)
              .select();
        } on PostgrestException catch (hata) {
          yanit = hata.code;
        }
        expect(yanit, anyOf(isEmpty, '42501'), reason: hesap.name);
      }
    });

    test('G14 tahmini satır sayısı da teklif verildiğini söylemez', () async {
      final dolu = await ihaleAc();
      final bos = await ihaleAc();
      await teklifVer(Hesap.firma1, dolu, _fiyat);
      await teklifVer(Hesap.firma3, dolu, _fiyat);
      for (final hesap in [Hesap.firma2, Hesap.kurum1, Hesap.yonetici]) {
        final istemci = await giris(hesap);
        for (final secenek in CountOption.values) {
          for (final tablo in ['teklif', 'teklif_ozeti']) {
            Future<int> say(DenemeIhalesi ihale) =>
                istemci.from(tablo).count(secenek).eq('ihale_id', ihale.id);
            expect(
              await say(dolu),
              await say(bos),
              reason: '${hesap.name}, $tablo, ${secenek.name}',
            );
          }
        }
      }
    });

    test(
      'G14 G25 G26 açık ihaleye gelen teklif özetlerden anlaşılmaz',
      () async {
        final ihale = await ihaleAc();
        final istemciler = {
          for (final hesap in [
            Hesap.yonetici,
            Hesap.denetci,
            Hesap.kurum1,
            Hesap.kurum2,
            Hesap.firma2,
          ])
            hesap: await giris(hesap),
        };

        Future<Map<String, Object?>> ozetler() async => {
          for (final MapEntry(key: hesap, value: istemci)
              in istemciler.entries) ...{
            '${hesap.name} ana sayfa': await istemci.rpc<Object?>(
              'ana_sayfa_ozeti',
            ),
            if (hesap == Hesap.yonetici || hesap == Hesap.denetci)
              '${hesap.name} rapor': await istemci.rpc<Object?>(
                'rapor_ozeti',
                params: {'p_baslangic': gun(0), 'p_bitis': gun(30)},
              ),
            '${hesap.name} kayıtlar': await istemci
                .from('islem_kaydi')
                .count(CountOption.exact),
            '${hesap.name} ihale': await istemci
                .from('ihale_ozeti')
                .select()
                .eq('id', ihale.id)
                .single(),
          },
        };

        final once = await ozetler();
        await teklifVer(Hesap.firma1, ihale, _fiyat);
        expect(await ozetler(), once);
      },
    );

    test('G26 teklif kaydı ihale kapanınca görünür, iptal edilirse hiç '
        'görünmez', () async {
      final kapanan = await ihaleAc();
      final iptalEdilen = await ihaleAc();
      for (final ihale in [kapanan, iptalEdilen]) {
        await teklifVer(Hesap.firma1, ihale, 5000);
        await teklifVer(Hesap.firma1, ihale, _fiyat);
      }
      Future<List<Object?>> kayitlar(Hesap hesap, DenemeIhalesi ihale) async {
        final satirlar = await (await giris(hesap))
            .from('islem_kaydi')
            .select('islem')
            .eq('ihale_id', ihale.id)
            .like('islem', 'teklif.%')
            .order('zaman', ascending: true);
        return [for (final satir in satirlar) satir['islem']];
      }

      for (final hesap in [Hesap.denetci, Hesap.yonetici]) {
        expect(await kayitlar(hesap, kapanan), isEmpty);
      }

      await servis
          .from('ihale')
          .update({
            'iptal_tarihi': DateTime.now().toUtc().toIso8601String(),
            'iptal_nedeni': 'Deneme için iptal edildi.',
          })
          .eq('id', iptalEdilen.id);
      await kapat(kapanan);
      await kapat(iptalEdilen);

      for (final hesap in [Hesap.denetci, Hesap.yonetici]) {
        expect(await kayitlar(hesap, kapanan), [
          'teklif.ver',
          'teklif.degistir',
        ]);
        expect(await kayitlar(hesap, iptalEdilen), isEmpty);
      }
    });

    test(
      'G16 G26 K6 kayıt ve bildirimlerde fiyat ve rakip adı geçmez',
      () async {
        final ihale = await ihaleAc();
        final kazanan = await teklifVer(Hesap.firma1, ihale, _fiyat);
        await teklifVer(Hesap.firma2, ihale, _fiyat + 1);
        await teklifVer(Hesap.firma2, ihale, _fiyat + 2);
        await kapat(ihale);
        await _kazananSec(ihale, kazanan);

        final kayitlar = await servis
            .from('islem_kaydi')
            .select('aciklama')
            .eq('ihale_id', ihale.id);
        final bildirimler = await servis
            .from('bildirim')
            .select('metin')
            .eq('ihale_id', ihale.id);
        expect(kayitlar, isNotEmpty);
        expect(bildirimler, isNotEmpty);

        final metinler = jsonEncode([...kayitlar, ...bildirimler])
            .replaceAll(ihale.baslik, '');
        for (final yasak in ['73', 'Örnek Medikal', 'Deneme Tıbbi Cihaz']) {
          expect(metinler, isNot(contains(yasak)));
        }
      },
    );

    test('K6 reddedilen teklifin hata mesajında fiyat geçmez', () async {
      final ihale = await ihaleAc();
      const sinirUstu = 1000000001;
      await expectLater(
        teklifVer(Hesap.firma1, ihale, sinirUstu),
        throwsA(
          isA<PostgrestException>()
              .having((h) => h.hint, 'hint', 'G12')
              .having(
                (h) => h.toString(),
                'metin',
                isNot(contains('$sinirUstu')),
              ),
        ),
      );
    });

    test('G24 soruyu hangi firmanın sorduğu kimseye görünmez', () async {
      final ihale = await ihaleAc();
      final soran = await giris(Hesap.firma1);
      await soran.rpc<String>(
        'soru_sor',
        params: {
          'p_ihale_id': ihale.id,
          'p_soru': 'Teslimat birden çok partide yapılabilir mi?',
        },
      );

      for (final hesap in Hesap.values) {
        final istemci = await giris(hesap);
        await yetkisiz(istemci.from('ihale_sorusu').select());
        await yetkisiz(
          istemci.from('ihale').select('id, ihale_sorusu(firma_id)'),
        );
        final sorular = await istemci.rpc<List<dynamic>>(
          'ihale_sorulari',
          params: {'p_ihale_id': ihale.id},
        );
        final soru = sorular.single as Map<String, dynamic>;
        expect(soru.keys, {
          'id',
          'soru',
          'yanit',
          'soruldu',
          'yanitlandi',
          'benim',
        });
        expect(soru['benim'], hesap == Hesap.firma1, reason: hesap.name);
      }

      final kurum = await giris(Hesap.kurum1);
      final bildirimler = await kurum
          .from('bildirim')
          .select('metin')
          .eq('ihale_id', ihale.id);
      expect(bildirimler, [
        {'metin': '${ihale.baslik} ihalesine yeni soru geldi.'},
      ]);
      final kayitlar = await servis
          .from('islem_kaydi')
          .select('islem')
          .eq('ihale_id', ihale.id);
      expect(kayitlar, [
        {'islem': 'ihale.ekle'},
      ]);
    });
  });

  test(
    'G11 G16 G26 teklif, sonuç ve kayıt tablolarına doğrudan yazılamaz',
    () async {
      final ihale = await ihaleAc();
      final teklifId = await teklifVer(Hesap.firma1, ihale, _fiyat);
      await kapat(ihale);
      final teklif = await servis
          .from('teklif')
          .select('firma_id, urun_id')
          .eq('id', teklifId)
          .single();

      for (final hesap in Hesap.values) {
        final istemci = await giris(hesap);
        for (final (tablo, sutun, yeniSatir, degisiklik) in [
          (
            'teklif',
            'ihale_id',
            {
              'ihale_id': ihale.id,
              ...teklif,
              'birim_fiyat_kurus': 1,
              'teslim_gunu': 1,
            },
            {'birim_fiyat_kurus': 1},
          ),
          (
            'ihale_sonucu',
            'ihale_id',
            {
              'ihale_id': ihale.id,
              'teklif_id': teklifId,
              'gerekce': 'Doğrudan yazılan sonuç.',
            },
            {'gerekce': 'Değiştirilen gerekçe.'},
          ),
          (
            'islem_kaydi',
            'ihale_id',
            {
              'yapan_adi': 'Sahte',
              'islem': 'ihale.ekle',
              'aciklama': 'Sahte kayıt',
            },
            {'aciklama': 'Değiştirilen kayıt'},
          ),
        ]) {
          await yetkisiz(istemci.from(tablo).insert(yeniSatir));
          await yetkisiz(
            istemci.from(tablo).update(degisiklik).eq(sutun, ihale.id),
          );
          await yetkisiz(istemci.from(tablo).delete().eq(sutun, ihale.id));
        }
      }
    },
  );
}

/// Teklife giden bütün okuma yollarının boş döndüğünü doğrular.
Future<void> _goremez(
  SupabaseClient istemci,
  DenemeIhalesi ihale,
  String teklifId,
) async {
  for (final MapEntry(key: yol, value: satirlar) in (await _okumaYollari(
    istemci,
    ihale,
    teklifId,
  )).entries) {
    expect(satirlar, isEmpty, reason: yol);
  }
}

/// Aynı yolların teklifi getirdiğini doğrular. Yollar yanlış yazılsaydı [_goremez] her zaman geçerdi.
Future<void> _gorur(
  SupabaseClient istemci,
  DenemeIhalesi ihale,
  String teklifId,
) async {
  for (final MapEntry(key: yol, value: satirlar) in (await _okumaYollari(
    istemci,
    ihale,
    teklifId,
  )).entries) {
    expect(satirlar, hasLength(1), reason: yol);
  }
}

Future<Map<String, List<dynamic>>> _okumaYollari(
  SupabaseClient istemci,
  DenemeIhalesi ihale,
  String teklifId,
) async {
  final iliskili = await istemci
      .from('ihale')
      .select('teklif(birim_fiyat_kurus)')
      .eq('id', ihale.id)
      .single();
  return {
    'tablodan liste': await istemci
        .from('teklif')
        .select()
        .eq('ihale_id', ihale.id),
    'tablodan kimlikle': await istemci
        .from('teklif')
        .select()
        .eq('id', teklifId),
    'görünümden liste': await istemci
        .from('teklif_ozeti')
        .select()
        .eq('ihale_id', ihale.id),
    'görünümden kimlikle': await istemci
        .from('teklif_ozeti')
        .select()
        .eq('id', teklifId),
    'ihaleyle ilişkili': iliskili['teklif'] as List<dynamic>,
    'şart yanıtları': await istemci
        .from('teklif_sart_yaniti')
        .select()
        .eq('teklif_id', teklifId),
  };
}

Future<int> _teklifSayisi(SupabaseClient istemci, DenemeIhalesi ihale) =>
    istemci.rpc<int>('teklif_sayisi', params: {'p_ihale_id': ihale.id});

Future<void> _kazananSec(DenemeIhalesi ihale, String teklifId) async {
  final kurum = await giris(Hesap.kurum1);
  await kurum.rpc<void>(
    'kazanan_sec',
    params: {
      'p_ihale_id': ihale.id,
      'p_teklif_id': teklifId,
      'p_gerekce': 'Şartları karşılayan en uygun teklif.',
    },
  );
}
