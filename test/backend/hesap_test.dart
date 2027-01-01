@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase/supabase.dart';

import 'ortak.dart';

void main() {
  ortamiHazirla();

  group('Kayıt', () {
    test('G20 kayıt olan kurum beklemede başlar', () async {
      final istemci = oturumsuz();
      final bilgi = kayitBilgisi('kurum');
      final yanit = await istemci.auth.signUp(
        email: geciciEposta(),
        password: 'deneme-sifresi',
        data: bilgi,
      );
      final id = yanit.user!.id;
      addTearDown(() => hesapSil(id));

      final profil = await istemci
          .from('profil')
          .select('rol_kodu, durum, vergi_no, kurum(ad, sehir_id)')
          .single();
      expect(profil, {
        'rol_kodu': 'kurum',
        'durum': 'beklemede',
        'vergi_no': bilgi['vergi_no'],
        'kurum': {'ad': bilgi['kurulus_adi'], 'sehir_id': 34},
      });
    });

    for (final rol in ['yonetici', 'olmayan_rol', null]) {
      test('G21 $rol rolüyle kayıt olunamaz', () async {
        final eposta = geciciEposta();
        await expectLater(
          oturumsuz().auth.signUp(
            email: eposta,
            password: 'deneme-sifresi',
            data: {...kayitBilgisi('denetci'), 'rol': rol},
          ),
          throwsA(isA<AuthException>()),
        );
        expect(
          await servis.from('profil').select('id').eq('eposta', eposta),
          isEmpty,
        );
      });
    }

    test(
      'G21 kayıttan sonra değiştirilen hesap bilgisi rolü değiştirmez',
      () async {
        final hesap = await hesapAc('denetci', durum: 'onayli');
        await hesap.istemci.auth.updateUser(
          UserAttributes(data: {'rol': 'yonetici'}),
        );
        final profil = await hesap.istemci
            .from('profil')
            .select('rol_kodu')
            .eq('id', hesap.id)
            .single();
        expect(profil['rol_kodu'], 'denetci');
        await yetkisiz(
          hesap.istemci.rpc<void>(
            'rol_degistir',
            params: {'p_profil_id': hesap.id, 'p_rol': 'yonetici'},
          ),
        );
      },
    );
  });

  group('Onaysız hesap', () {
    for (final durum in ['beklemede', 'askida']) {
      test('G20 $durum hesap yalnızca kendi bilgisini görür', () async {
        final hesap = await hesapAc('kurum', durum: durum);
        final istemci = hesap.istemci;

        for (final tablo in [
          'ihale',
          'ihale_ozeti',
          'ihale_sarti',
          'firma',
          'urun',
          'kategori',
          'teklif',
          'teklif_ozeti',
          'islem_kaydi',
        ]) {
          expect(await istemci.from(tablo).select(), isEmpty, reason: tablo);
        }
        final profiller = await istemci.from('profil').select('id, durum');
        expect(profiller, [
          {'id': hesap.id, 'durum': durum},
        ]);
        expect(await istemci.from('kurum').select(), hasLength(1));
      });
    }

    test('G20 beklemedeki kurum ihale açamaz, onaylanınca açar', () async {
      final hesap = await hesapAc('kurum');
      Future<String> ihaleKaydet() async {
        final tur = await servis
            .from('urun_turu')
            .select('id, kategori_id')
            .eq('ad', 'Sedye')
            .single();
        return hesap.istemci.rpc<String>(
          'ihale_kaydet',
          params: {
            'p_id': null,
            'p_baslik': 'Deneme İhalesi ${hesap.id}',
            'p_aciklama': 'Onay bekleyen kurumun ihalesi.',
            'p_kategori_id': tur['kategori_id'],
            'p_urun_turu_id': tur['id'],
            'p_miktar': 1,
            'p_yayin_tarihi': gun(1),
            'p_son_tarih': gun(2),
            'p_sartlar': <String>[],
          },
        );
      }

      await yetkisiz(ihaleKaydet());

      final yonetici = await giris(Hesap.yonetici);
      await yonetici.rpc<void>(
        'hesap_durumu_degistir',
        params: {'p_profil_id': hesap.id, 'p_durum': 'onayli', 'p_not': null},
      );
      addTearDown(
        () => servis
            .from('islem_kaydi')
            .delete()
            .like('aciklama', 'Deneme Kuruluşu%'),
      );

      final id = await ihaleKaydet();
      addTearDown(() async {
        await servis.from('ihale').delete().eq('id', id);
        await servis
            .from('islem_kaydi')
            .delete()
            .like('aciklama', 'Deneme İhalesi ${hesap.id}%');
      });
      final bildirimler = await hesap.istemci.from('bildirim').select('metin');
      expect(bildirimler, [
        {'metin': 'Hesabınız onaylandı.'},
      ]);
    });

    test('G20 oturumu açıkken askıya alınan firma veri göremez', () async {
      final hesap = await hesapAc('firma', durum: 'onayli');
      expect(await hesap.istemci.from('ihale').select('id'), isNotEmpty);

      await durumYaz(hesap.id, 'askida');

      expect(await hesap.istemci.from('ihale').select('id'), isEmpty);
      await yetkisiz(hesap.istemci.rpc<Object?>('ana_sayfa_ozeti'));
    });
  });

  group('Kendi hesabı', () {
    test('kullanıcı adını ve telefonunu değiştirebilir', () async {
      final hesap = await hesapAc('kurum', durum: 'onayli');
      final satirlar = await hesap.istemci
          .from('profil')
          .update({'ad_soyad': 'Yeni Ad', 'telefon': '0312 000 00 00'})
          .eq('id', hesap.id)
          .select('ad_soyad');
      expect(satirlar, hasLength(1));
    });

    test(
      'G21 rolünü, durumunu ve onaylanan bilgilerini değiştiremez',
      () async {
        final hesap = await hesapAc('kurum', durum: 'onayli');
        final istemci = hesap.istemci;
        for (final MapEntry(key: sutun, value: deger) in {
          'rol_kodu': 'yonetici',
          'durum': 'askida',
          'durum_notu': 'Kendi notum',
          'vergi_no': '9999999999',
          'eposta': 'baska@ornek.test',
        }.entries) {
          await yetkisiz(
            istemci.from('profil').update({sutun: deger}).eq('id', hesap.id),
          );
        }
        await yetkisiz(
          istemci
              .from('kurum')
              .update({'ad': 'Başka Hastane'})
              .eq('profil_id', hesap.id),
        );
      },
    );

    test('G21 yönetici kendi rolünü ve durumunu değiştiremez', () async {
      final yonetici = await giris(Hesap.yonetici);
      final id = yonetici.auth.currentUser!.id;
      await reddedilir(
        yonetici.rpc<void>(
          'hesap_durumu_degistir',
          params: {
            'p_profil_id': id,
            'p_durum': 'askida',
            'p_not': 'Deneme nedeni',
          },
        ),
        'P0001',
        kural: 'G21',
      );
      await reddedilir(
        yonetici.rpc<void>(
          'rol_degistir',
          params: {'p_profil_id': id, 'p_rol': 'denetci'},
        ),
        'P0001',
        kural: 'G21',
      );
    });
  });

  group('Başkasının hesabı', () {
    for (final hesap in [Hesap.kurum1, Hesap.firma1, Hesap.denetci]) {
      test('${hesap.name} yalnızca kendi profilini görür', () async {
        final istemci = await giris(hesap);
        final satirlar = await istemci.from('profil').select('eposta');
        expect(satirlar, [
          {'eposta': hesap.eposta},
        ]);
      });

      test('G21 ${hesap.name} hesap, rol ve yetki değiştiremez', () async {
        final istemci = await giris(hesap);
        final hedef = await servis
            .from('profil')
            .select('id')
            .eq('eposta', Hesap.firma3.eposta)
            .single();
        await yetkisiz(
          istemci.rpc<void>(
            'hesap_durumu_degistir',
            params: {
              'p_profil_id': hedef['id'],
              'p_durum': 'askida',
              'p_not': 'Deneme nedeni',
            },
          ),
        );
        await yetkisiz(
          istemci.rpc<void>(
            'rol_degistir',
            params: {'p_profil_id': hedef['id'], 'p_rol': 'yonetici'},
          ),
        );
        await yetkisiz(
          istemci.rpc<void>(
            'rol_yetkisi_degistir',
            params: {'p_rol': 'firma', 'p_yetki': 'ihale.oku', 'p_acik': false},
          ),
        );
        await yetkisiz(
          istemci.from('rol_yetki').insert({
            'rol_kodu': 'firma',
            'yetki_kodu': 'teklif.incele',
          }),
        );
      });
    }

    test('başkasının profili ve firması güncellenemez', () async {
      final firma = await giris(Hesap.firma1);
      final digerleri = await firma
          .from('profil')
          .update({'telefon': '0312 000 00 00'})
          .neq('id', firma.auth.currentUser!.id)
          .select('id');
      expect(digerleri, isEmpty);
      final firmalar = await firma
          .from('firma')
          .update({'tanitim': 'Değişti'})
          .neq('profil_id', firma.auth.currentUser!.id)
          .select('id');
      expect(firmalar, isEmpty);
    });

    test('bildirim yazılamaz ve metni değiştirilemez', () async {
      final firma = await giris(Hesap.firma1);
      await yetkisiz(
        firma.from('bildirim').insert({
          'profil_id': firma.auth.currentUser!.id,
          'tur': 'hesap',
          'metin': 'Sahte bildirim',
        }),
      );
      await yetkisiz(
        firma
            .from('bildirim')
            .update({'metin': 'Değişti'})
            .eq('profil_id', firma.auth.currentUser!.id),
      );
    });
  });

  group('Oturumsuz istek', () {
    test('yalnızca şehirleri okur', () async {
      final istemci = oturumsuz();
      expect(await istemci.from('sehir').select('id'), hasLength(81));
      for (final tablo in [
        'rol',
        'yetki',
        'rol_yetki',
        'profil',
        'kurum',
        'firma',
        'kategori',
        'urun_turu',
        'urun',
        'ihale',
        'ihale_sarti',
        'ihale_sorusu',
        'favori_ihale',
        'teklif',
        'teklif_sart_yaniti',
        'ihale_sonucu',
        'bildirim',
        'bildirim_tercihi',
        'islem_kaydi',
        'ihale_ozeti',
        'teklif_ozeti',
      ]) {
        await yetkisiz(istemci.from(tablo).select());
      }
    });

    test('işlem fonksiyonlarını çağıramaz', () async {
      final istemci = oturumsuz();
      await yetkisiz(istemci.rpc<Object?>('ana_sayfa_ozeti'));
      await yetkisiz(
        istemci.rpc<Object?>(
          'teklif_sayisi',
          params: {'p_ihale_id': '00000000-0000-0000-0000-000000000000'},
        ),
      );
    });
  });

  test('yardımcı fonksiyonlar API üzerinden çağrılamaz', () async {
    final yonetici = await giris(Hesap.yonetici);
    await reddedilir(
      yonetici
          .schema('ozel')
          .rpc<Object?>('yetkim_var', params: {'p_yetki': 'rol.yonet'}),
      'PGRST106',
    );
  });
}
