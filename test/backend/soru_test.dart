@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/ihale_sorusu.dart';
import 'package:medihale_mobil/repositories/soru_repository.dart';

import 'ortak.dart';

/// Soru kuralları uygulamanın kendi repository koduyla denenir. Soranın gizliliği
/// gizlilik_test.dart dosyasındadır.
void main() {
  ortamiHazirla();

  Future<SoruRepository> sorular(Hesap hesap) async =>
      SoruRepository(await giris(hesap));

  Future<IhaleSorusu> sor(DenemeIhalesi ihale, String soru) async {
    final depo = await sorular(Hesap.firma1);
    await depo.sor(ihale.id, soru);
    return (await depo.sorular(ihale.id)).first;
  }

  Future<List<String>> bildirimler(Hesap hesap, DenemeIhalesi ihale) async {
    final satirlar = await (await giris(hesap))
        .from('bildirim')
        .select('metin')
        .eq('ihale_id', ihale.id)
        .eq('tur', 'soru');
    return [for (final satir in satirlar) satir['metin'] as String];
  }

  final kapali = kuralHatasi('G24', 'Soru yalnızca ihale açıkken sorulabilir.');

  test('F13 soru sorulur, yanıtlanır ve yalnızca sorana bildirilir', () async {
    final ihale = await ihaleAc();
    await sor(ihale, 'Birinci sorunun metni');
    final soru = await sor(ihale, '  Teslimat tek seferde mi?\n');
    expect(soru.soru, 'Teslimat tek seferde mi?');
    expect((soru.yanit, soru.yanitlandi, soru.benim), (null, null, true));

    final kurum = await sorular(Hesap.kurum1);
    await kurum.yanitla(soru.id, ' Evet, tek seferde. ');
    final [yanitli, yanitsiz] = await kurum.sorular(ihale.id);
    expect(yanitli.id, soru.id, reason: 'yeniden eskiye');
    expect(yanitli.yanit, 'Evet, tek seferde.');
    expect(yanitli.yanitlandi, isNotNull);
    expect(yanitli.benim, isFalse);
    expect(yanitsiz.yanit, isNull);

    expect(await bildirimler(Hesap.kurum1, ihale), [
      '${ihale.baslik} ihalesine yeni soru geldi.',
      '${ihale.baslik} ihalesine yeni soru geldi.',
    ]);
    expect(await bildirimler(Hesap.firma1, ihale), [
      '${ihale.baslik}: sorunuz yanıtlandı.',
    ]);
    expect(await bildirimler(Hesap.firma2, ihale), isEmpty);
  });

  test('G24 yakında, kapalı ve iptal ihalede sorulmaz, yanıtlanmaz', () async {
    final ihale = await ihaleAc();
    final soru = await sor(ihale, 'Teslimat tek seferde mi?');
    final firma = await sorular(Hesap.firma1);
    final kurum = await sorular(Hesap.kurum1);

    Future<void> ikisiDeReddedilir(String durum) async {
      await expectLater(
        firma.sor(ihale.id, 'Geç kalan sorunun metni'),
        throwsA(kapali),
        reason: durum,
      );
      await expectLater(
        kurum.yanitla(soru.id, 'Evet.'),
        throwsA(
          kuralHatasi('G24', 'Soru yalnızca ihale açıkken yanıtlanabilir.'),
        ),
        reason: durum,
      );
    }

    await kapat(ihale);
    await ikisiDeReddedilir('kapalı');
    await tarihYaz(ihale, 1, 7);
    await ikisiDeReddedilir('yakında');
    await tarihYaz(ihale, 0, 7);
    await servis
        .from('ihale')
        .update({
          'iptal_tarihi': DateTime.now().toUtc().toIso8601String(),
          'iptal_nedeni': 'Deneme için iptal edildi.',
        })
        .eq('id', ihale.id);
    await ikisiDeReddedilir('iptal');
    expect(await firma.sorular(ihale.id), hasLength(1));
  });

  test('G24 yanıt bir kez verilir', () async {
    final ihale = await ihaleAc();
    final soru = await sor(ihale, 'Teslimat tek seferde mi?');
    final kurum = await sorular(Hesap.kurum1);
    await kurum.yanitla(soru.id, 'Evet.');
    await expectLater(
      kurum.yanitla(soru.id, 'Hayır.'),
      throwsA(kuralHatasi('G24', 'Bu soru yanıtlanmış, yanıt değiştirilemez.')),
    );
    expect((await kurum.sorular(ihale.id)).single.yanit, 'Evet.');
  });

  test('yalnızca firma sorar, yalnızca ihalenin kurumu yanıtlar', () async {
    final ihale = await ihaleAc();
    final soru = await sor(ihale, 'Teslimat tek seferde mi?');
    for (final hesap in Hesap.values) {
      final depo = await sorular(hesap);
      if (!hesap.name.startsWith('firma')) {
        await expectLater(
          depo.sor(ihale.id, 'Yetkisiz sorunun metni'),
          throwsA(yetkiHatasi),
          reason: hesap.name,
        );
      }
      if (hesap != Hesap.kurum1) {
        await expectLater(
          depo.yanitla(soru.id, 'Yetkisiz yanıt'),
          throwsA(yetkiHatasi),
          reason: hesap.name,
        );
      }
      expect((await depo.sorular(ihale.id)).single.yanit, isNull);
    }
  });

  test('soru 10-500, yanıt 1-1000 karakterdir', () async {
    final ihale = await ihaleAc();
    final firma = await sorular(Hesap.firma1);
    for (final uzunluk in [9, 501]) {
      await expectLater(
        firma.sor(ihale.id, 'a' * uzunluk),
        throwsA(
          kuralHatasi('G24', 'Soru 10 ile 500 karakter arasında olmalıdır.'),
        ),
        reason: '$uzunluk karakter',
      );
    }
    final kisa = await sor(ihale, 'a' * 10);
    final uzun = await sor(ihale, 'a' * 500);

    final kurum = await sorular(Hesap.kurum1);
    for (final yanit in ['  ', 'a' * 1001]) {
      await expectLater(
        kurum.yanitla(kisa.id, yanit),
        throwsA(
          kuralHatasi('G24', 'Yanıt 1 ile 1000 karakter arasında olmalıdır.'),
        ),
        reason: '${yanit.length} karakter',
      );
    }
    await kurum.yanitla(kisa.id, 'a');
    await kurum.yanitla(uzun.id, 'a' * 1000);
  });
}
