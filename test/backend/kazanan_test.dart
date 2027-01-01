@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/teklif_sonucu.dart';
import 'package:medihale_mobil/repositories/teklif_repository.dart';

import 'ortak.dart';

const _gerekce = 'Şartları karşılayan en düşük fiyat.';

/// Kazanan seçimi (G16). Kaybedene ne göründüğü gizlilik_test.dart dosyasındadır.
void main() {
  ortamiHazirla();

  Future<TeklifRepository> teklifler(Hesap hesap) async =>
      TeklifRepository(await giris(hesap));

  Future<List<Map<String, dynamic>>> sonucSatirlari(DenemeIhalesi ihale) =>
      servis.from('ihale_sonucu').select().eq('ihale_id', ihale.id);

  Future<TeklifSonucu> sonucu(Hesap firma, DenemeIhalesi ihale) async {
    final teklif = await (await teklifler(firma))
        .firmaninTeklifi(ihale.id, firmaId: await kurulusId(firma, 'firma'));
    return teklif!.teklif.sonuc;
  }

  test('F17 seçim kaydedilir, her firma kendi sonucunu görür', () async {
    final ihale = await ihaleAc();
    final kazanan = await teklifVer(Hesap.firma1, ihale, 4850);
    await teklifVer(Hesap.firma2, ihale, 5000);
    await teklifVer(Hesap.firma3, ihale, 5100);
    await kapat(ihale);
    final kurum = await teklifler(Hesap.kurum1);
    expect(await kurum.ihaleSonucu(ihale.id), isNull);

    await kurum.kazananSec(
      ihale.id,
      teklifId: kazanan,
      gerekce: '  $_gerekce\n',
    );
    for (final hesap in [Hesap.kurum1, Hesap.denetci]) {
      final sonuc = await (await teklifler(hesap)).ihaleSonucu(ihale.id);
      expect(
        (sonuc?.ihaleId, sonuc?.teklifId, sonuc?.gerekce),
        (ihale.id, kazanan, _gerekce),
        reason: hesap.name,
      );
    }
    for (final (firma, beklenen) in [
      (Hesap.firma1, TeklifSonucu.kazandi),
      (Hesap.firma2, TeklifSonucu.kaybetti),
      (Hesap.firma3, TeklifSonucu.kaybetti),
    ]) {
      expect(await sonucu(firma, ihale), beklenen, reason: firma.name);
      // Karar ve gerekçe firmalara kapalıdır, kazanana da.
      expect(await (await teklifler(firma)).ihaleSonucu(ihale.id), isNull);
    }
  });

  test('G16 ihale kapanmadan veya iptal edilince seçilemez', () async {
    final ihale = await ihaleAc();
    final teklifId = await teklifVer(Hesap.firma1, ihale, 4850);
    final kurum = await teklifler(Hesap.kurum1);

    Future<void> reddeder(String durum) => expectLater(
      kurum.kazananSec(ihale.id, teklifId: teklifId, gerekce: _gerekce),
      throwsA(
        kuralHatasi(
          'G16',
          'Kazanan yalnızca ihale kapandıktan sonra seçilebilir.',
        ),
      ),
      reason: durum,
    );

    await reddeder('açık');
    await tarihYaz(ihale, -10, 0);
    await reddeder('son gün');
    await kapat(ihale);
    await servis
        .from('ihale')
        .update({
          'iptal_tarihi': DateTime.now().toUtc().toIso8601String(),
          'iptal_nedeni': 'Deneme için iptal edildi.',
        })
        .eq('id', ihale.id);
    await reddeder('iptal');
    expect(await sonucSatirlari(ihale), isEmpty);
  });

  test('G16 ikinci seçim reddedilir, ilki değişmez', () async {
    final ihale = await ihaleAc();
    final ilk = await teklifVer(Hesap.firma1, ihale, 4850);
    final ikinci = await teklifVer(Hesap.firma2, ihale, 5000);
    await kapat(ihale);
    final kurum = await teklifler(Hesap.kurum1);
    await kurum.kazananSec(ihale.id, teklifId: ilk, gerekce: _gerekce);

    for (final teklifId in [ilk, ikinci]) {
      await expectLater(
        kurum.kazananSec(ihale.id, teklifId: teklifId, gerekce: _gerekce),
        throwsA(
          kuralHatasi(
            'G16',
            'Bu ihalenin kazananı seçilmiş, seçim değiştirilemez.',
          ),
        ),
      );
    }
    expect((await sonucSatirlari(ihale)).single['teklif_id'], ilk);
    expect(await sonucu(Hesap.firma1, ihale), TeklifSonucu.kazandi);
    expect(await sonucu(Hesap.firma2, ihale), TeklifSonucu.kaybetti);
  });

  test('G16 aynı anda yapılan iki seçimden yalnızca biri geçer', () async {
    final ihale = await ihaleAc();
    final adaylar = [
      await teklifVer(Hesap.firma1, ihale, 4850),
      await teklifVer(Hesap.firma2, ihale, 5000),
    ];
    await kapat(ihale);
    final kurum = await teklifler(Hesap.kurum1);
    final gecen = await Future.wait([
      for (final teklifId in adaylar)
        kurum
            .kazananSec(ihale.id, teklifId: teklifId, gerekce: _gerekce)
            .then((_) => true)
            .onError<KuralHatasi>((hata, _) => false),
    ]);
    expect(gecen.where((gecti) => gecti), hasLength(1));
    final kazananlar = await servis
        .from('teklif')
        .select('id')
        .eq('ihale_id', ihale.id)
        .eq('sonuc', 'kazandi');
    expect(
      kazananlar.single['id'],
      (await sonucSatirlari(ihale)).single['teklif_id'],
    );
  });

  test('G16 yalnızca bu ihaleye verilmiş teklif seçilir', () async {
    final ihale = await ihaleAc();
    final baska = await ihaleAc();
    final buTeklif = await teklifVer(Hesap.firma1, ihale, 4850);
    final baskaTeklif = await teklifVer(Hesap.firma2, baska, 5000);
    await kapat(ihale);
    await kapat(baska);
    final kurum = await teklifler(Hesap.kurum1);
    await expectLater(
      kurum.kazananSec(ihale.id, teklifId: baskaTeklif, gerekce: _gerekce),
      throwsA(
        kuralHatasi('G16', 'Bu ihaleye verilmiş tekliflerden birini seçin.'),
      ),
    );
    expect(await sonucSatirlari(ihale), isEmpty);
    await kurum.kazananSec(ihale.id, teklifId: buTeklif, gerekce: _gerekce);
  });

  test('G16 gerekçe 10 ile 500 karakter arasındadır', () async {
    final kisa = await ihaleAc();
    final uzun = await ihaleAc();
    final kisaTeklif = await teklifVer(Hesap.firma1, kisa, 4850);
    final uzunTeklif = await teklifVer(Hesap.firma1, uzun, 4850);
    await kapat(kisa);
    await kapat(uzun);
    final kurum = await teklifler(Hesap.kurum1);

    for (final gerekce in ['', ' ' * 12, 'ş' * 9, 'ş' * 501]) {
      await expectLater(
        kurum.kazananSec(kisa.id, teklifId: kisaTeklif, gerekce: gerekce),
        throwsA(
          kuralHatasi('G16', 'Gerekçe 10 ile 500 karakter arasında olmalıdır.'),
        ),
        reason: '${gerekce.length} karakter',
      );
    }
    await kurum.kazananSec(kisa.id, teklifId: kisaTeklif, gerekce: 'ş' * 10);
    await kurum.kazananSec(uzun.id, teklifId: uzunTeklif, gerekce: 'ş' * 500);
  });

  test('G16 ihaleyi açan kurumdan başkası seçemez', () async {
    final ihale = await ihaleAc();
    final teklifId = await teklifVer(Hesap.firma1, ihale, 4850);
    await kapat(ihale);
    for (final hesap in Hesap.values.where((h) => h != Hesap.kurum1)) {
      await expectLater(
        (await teklifler(hesap))
            .kazananSec(ihale.id, teklifId: teklifId, gerekce: _gerekce),
        throwsA(yetkiHatasi),
        reason: hesap.name,
      );
    }
    expect(await sonucSatirlari(ihale), isEmpty);
  });

  test('F19 sonuç bildirimini kapatan firmaya bildirim gitmez', () async {
    final ihale = await ihaleAc();
    final kazanan = await teklifVer(Hesap.firma1, ihale, 4850);
    await teklifVer(Hesap.firma2, ihale, 5000);
    await kapat(ihale);
    final firma = await giris(Hesap.firma2);
    final profilId = firma.auth.currentUser!.id;
    Future<void> tercih({required bool acik}) => servis
        .from('bildirim_tercihi')
        .update({'sonuc': acik})
        .eq('profil_id', profilId);
    addTearDown(() => tercih(acik: true));
    await tercih(acik: false);

    await (await teklifler(Hesap.kurum1))
        .kazananSec(ihale.id, teklifId: kazanan, gerekce: _gerekce);
    final bildirimler = await servis
        .from('bildirim')
        .select('profil_id')
        .eq('ihale_id', ihale.id)
        .eq('tur', 'sonuc');
    expect(bildirimler, [
      {'profil_id': (await giris(Hesap.firma1)).auth.currentUser!.id},
    ]);
  });
}
