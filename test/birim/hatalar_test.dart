import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/dogrulama.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  PostgrestException kisitHatasi(String kisit, {String kod = '23514'}) =>
      PostgrestException(
        message:
            'new row for relation "teklif" violates check constraint "$kisit"',
        code: kod,
        details: 'Failing row contains (4850, 10).',
      );

  Matcher kuralHatasi(Object mesaj, {String? kural}) => isA<KuralHatasi>()
      .having((h) => h.mesaj, 'mesaj', mesaj)
      .having((h) => h.kural, 'kural', kural);

  group('veritabanı hataları', () {
    test('P0001 fonksiyonun mesajını ve kural numarasını taşır', () {
      const hata = PostgrestException(
        message: 'Soru yalnızca ihale açıkken sorulabilir.',
        code: 'P0001',
        hint: 'G24',
      );
      expect(
        hatayaCevir(hata),
        kuralHatasi('Soru yalnızca ihale açıkken sorulabilir.', kural: 'G24'),
      );
    });

    test('42501 yetki hatasıdır ve İngilizce mesaj gösterilmez', () {
      const hata = PostgrestException(
        message: 'permission denied for table teklif',
        code: '42501',
      );
      expect(hatayaCevir(hata), isA<YetkiHatasi>());
      expect(hatayaCevir(hata).mesaj, 'Bu işlem için yetkiniz yok.');
    });

    test('23514 kısıt adından Türkçe mesaja çevrilir', () {
      expect(
        hatayaCevir(kisitHatasi('ihale_baslik_uzunlugu')),
        kuralHatasi('Başlık 3 ile 150 karakter arasında olmalı.', kural: 'G1'),
      );
    });

    test('23505 kısıt adından Türkçe mesaja çevrilir', () {
      const hata = PostgrestException(
        message: 'duplicate key value violates unique constraint "kategori_ad_benzersiz"',
        code: '23505',
      );
      expect(hatayaCevir(hata), kuralHatasi('Bu adda bir kategori zaten var.'));
    });

    test('23503: teklifte kullanılan ürün silinemez', () {
      const hata = PostgrestException(
        message:
            'update or delete on table "urun" violates foreign key constraint '
            '"teklif_urun_id_fkey" on table "teklif"',
        code: '23503',
      );
      expect(
        hatayaCevir(hata),
        kuralHatasi('Bu ürünle verilmiş teklif var, silinemez.'),
      );
    });

    test(
      'K6 tanınmayan kısıtta genel mesaj verilir, satırın değeri sızmaz',
      () {
        final sonuc = hatayaCevir(kisitHatasi('bilinmeyen_kisit'));
        expect(
          sonuc,
          kuralHatasi('Girilen bilgilerden biri uygun değil, kontrol edin.'),
        );
        expect(sonuc.toString(), isNot(contains('4850')));
      },
    );

    test('diğer kodlar beklenmeyen hatadır', () {
      const hata = PostgrestException(message: 'boom', code: 'PGRST202');
      expect(hatayaCevir(hata), isA<BeklenmeyenHata>());
    });
  });

  test('form ve veritabanı aynı sınır için aynı cümleyi kurar', () {
    final ikililer = {
      'ihale_baslik_uzunlugu': Dogrulama.baslik(''),
      'ihale_aciklama_uzunlugu': Dogrulama.aciklama(''),
      'ihale_miktar_siniri': Dogrulama.miktar('0'),
      'ihale_tarih_sirasi': Dogrulama.tarihler(
        DateTime(2027, 1, 2),
        DateTime(2027),
      ),
      'ihale_yil_araligi': Dogrulama.tarihler(DateTime(1999), DateTime(2027)),
      'ihale_iptal_nedeni_uzunlugu': Dogrulama.iptalNedeni(''),
      'ihale_sorusu_soru_uzunlugu': Dogrulama.soru(''),
      'ihale_sorusu_yanit_uzunlugu': Dogrulama.yanit(''),
      'ihale_sonucu_gerekce_uzunlugu': Dogrulama.gerekce(''),
      'teklif_fiyat_siniri': Dogrulama.birimFiyat('0'),
      'teklif_teslim_gunu_siniri': Dogrulama.teslimGunu('0'),
      'kategori_ad_uzunlugu': Dogrulama.kategoriAdi(''),
      'urun_turu_ad_uzunlugu': Dogrulama.urunTuruAdi(''),
      'urun_ad_uzunlugu': Dogrulama.urunAdi(''),
      'urun_aciklama_uzunlugu': Dogrulama.urunAciklamasi(''),
      'profil_ad_soyad_uzunlugu': Dogrulama.adSoyad(''),
      'kurum_ad_uzunlugu': Dogrulama.kurumAdi(''),
      'firma_ad_uzunlugu': Dogrulama.firmaAdi(''),
      'profil_telefon_bicimi': Dogrulama.telefon('1'),
      'kurum_adres_uzunlugu': Dogrulama.adres('a' * 301),
      'kurum_tanitim_uzunlugu': Dogrulama.tanitim('a' * 1001),
      'firma_tanitim_uzunlugu': Dogrulama.tanitim('a' * 1001),
      'profil_vergi_no_bicimi': Dogrulama.vergiNo(''),
      'profil_durum_notu_uzunlugu': Dogrulama.askiNedeni(''),
    };
    ikililer.forEach((kisit, formMesaji) {
      expect(
        hatayaCevir(kisitHatasi(kisit)).toString(),
        formMesaji,
        reason: kisit,
      );
    });
  });

  test('mesajı olan her kısıt veritabanında vardır', () {
    final tablolar = File('supabase/migrations/0001_tablolar.sql')
        .readAsStringSync();
    final kod = File('lib/core/hatalar.dart').readAsStringSync();
    final adlar = RegExp(
      "^  '([a-z_]+)': ",
      multiLine: true,
    ).allMatches(kod).map((e) => e[1]!).toSet();
    // Adı verilmeyen yabancı anahtarı PostgreSQL tablo ve sütundan türetir.
    adlar.remove('teklif_urun_id_fkey');

    expect(adlar, hasLength(greaterThan(20)));
    for (final ad in adlar) {
      expect(tablolar, contains('constraint $ad'), reason: ad);
    }
  });

  group('giriş hataları', () {
    test('hatalı girişte hangisinin yanlış olduğu söylenmez', () {
      const hata = AuthApiException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      );
      expect(hatayaCevir(hata), kuralHatasi('E-posta veya şifre yanlış.'));
    });

    test('sunucuya ulaşılamadıysa bağlantı hatasıdır', () {
      expect(hatayaCevir(AuthRetryableFetchException()), isA<BaglantiHatasi>());
    });

    test('sunucunun kendi hatası bağlantı hatası sayılmaz', () {
      expect(
        hatayaCevir(AuthRetryableFetchException(statusCode: '500')),
        isA<BeklenmeyenHata>(),
      );
    });

    test('tanınmayan kod beklenmeyen hatadır', () {
      const hata = AuthApiException('boom', code: 'baska_bir_kod');
      expect(hatayaCevir(hata), isA<BeklenmeyenHata>());
    });
  });

  test('zaman aşımı ve ağ hataları bağlantı hatasıdır', () {
    for (final hata in [
      TimeoutException('uzun sürdü'),
      const SocketException('Failed host lookup'),
      const HandshakeException('bağlantı koptu'),
    ]) {
      expect(hatayaCevir(hata), isA<BaglantiHatasi>(), reason: '$hata');
    }
  });

  test('açık bağlantı yanıt gelmeden koparsa bağlantı hatasıdır', () async {
    final sunucu = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(sunucu.close);
    sunucu.listen((baglanti) => baglanti.listen((_) => baglanti.destroy()));
    final istemci = PostgrestClient(
      'http://${sunucu.address.address}:${sunucu.port}',
    );
    addTearDown(istemci.dispose);

    await expectLater(
      hatayiCevirerek(
        () => istemci.from('profil').update({'ad_soyad': 'Deneme'}).eq('id', 1),
      ),
      throwsA(isA<BaglantiHatasi>()),
    );
  });

  test('çevrilmiş hata olduğu gibi kalır, yabancı hata beklenmeyendir', () {
    const hata = YetkiHatasi();
    expect(hatayaCevir(hata), same(hata));
    expect(hatayaCevir(StateError('boom')), isA<BeklenmeyenHata>());
  });
}
