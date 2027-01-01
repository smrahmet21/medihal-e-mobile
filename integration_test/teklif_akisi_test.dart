import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/models/teklif.dart';
import 'package:medihale_mobil/models/teklif_sonucu.dart';
import 'package:medihale_mobil/models/ihale_detayi.dart';
import 'package:medihale_mobil/widgets/aralik_karti.dart';
import 'package:medihale_mobil/widgets/etiketler.dart';
import 'package:medihale_mobil/widgets/teklif_karti.dart';

import 'ortak.dart';

/// Örnek veride geçmeyen tutar. Rakibin ekranında aranır.
const _fiyat = '73,19';

void main() {
  akis('ihale açılır, iki firma teklif verir, kazanan seçilir', (t) async {
    // Kurum ihale açar.
    await t.girisYap(Hesap.kurum1.eposta);
    final ihale = await t.ihaleAcEkrandan();

    // Birinci firma bildirimden ihaleye gider, aralığı görür ve teklif verir.
    await t.hesapDegistir(Hesap.firma1.eposta);
    await t.bildirimdenAc(Hesap.firma1, ihale, 'yeni_ihale');
    await t.dokun(anahtar(IhaleDugmesi.teklifVer));
    await t.bekle(anahtar('aralik')); // G17
    expect(
      t.widget<AralikKarti>(find.byType(AralikKarti)).durum.value,
      isNotNull,
    );
    await _teklifYaz(t, _fiyat);
    await t.bekle(anahtar(IhaleDugmesi.teklifiDuzenle)); // G13

    // İkinci firma aynı ihaleyi açar, ilk tekliften haberi olmaz (G14).
    await t.hesapDegistir(Hesap.firma2.eposta);
    await t.bildirimdenAc(Hesap.firma2, ihale, 'yeni_ihale');
    expect(anahtar('teklifSayisi'), findsNothing);
    expect(anahtar(IhaleDugmesi.teklifleriGor), findsNothing);
    _izYok(await t.sayfadakiYazilar());
    await t.dokun(anahtar(IhaleDugmesi.teklifVer));
    await t.bekle(anahtar('aralik'));
    _izYok(await t.sayfadakiYazilar());
    await _teklifYaz(t, '80');
    await t.bekle(anahtar(IhaleDugmesi.teklifiDuzenle));

    // Kurum açık ihalede yalnızca sayıyı görür (G15).
    await t.hesapDegistir(Hesap.kurum1.eposta);
    await t.listedeDokun(anahtar(ihale.id));
    await t.bekle(anahtar('teklifSayisi'));
    expect(anahtar(IhaleDugmesi.teklifleriGor), findsNothing);
    await t.ac('/ihaleler/${ihale.id}/teklifler');
    await t.bekle(anahtar('engel'));
    expect(find.byType(TeklifKarti), findsNothing);
    _izYok(await t.sayfadakiYazilar());

    // Son tarih geçer. Kurum teklifleri görür ve kazananı seçer.
    await kapat(ihale);
    await t.hesapDegistir(Hesap.kurum1.eposta);
    await t.listedeDokun(anahtar(ihale.id));
    await t.dokun(anahtar(IhaleDugmesi.teklifleriGor));
    await t.bekle(find.byType(TeklifKarti));
    expect(find.byType(TeklifKarti), findsNWidgets(2));
    await t.geri();
    await t.dokun(anahtar(IhaleDugmesi.kazananSec));
    await t.dokun(
      find.byWidgetPredicate(
        (oge) =>
            oge is RadioListTile<Teklif> && oge.value.birimFiyatKurus == 7319,
      ),
    );
    await t.doldur('gerekce', 'Şartları karşılayan en düşük fiyat.');
    await t.dokun(anahtar('gonder'));
    await t.dokun(anahtar('onay'));
    await t.bekle(find.byType(KazananEtiketi));
    final kazanan = t.widget<TeklifKarti>(
      find.ancestor(
        of: find.byType(KazananEtiketi),
        matching: find.byType(TeklifKarti),
      ),
    );
    expect(kazanan.teklif.birimFiyatKurus, 7319);

    // Her firma yalnızca kendi sonucunu öğrenir (G16).
    for (final (hesap, sonuc) in [
      (Hesap.firma1, TeklifSonucu.kazandi),
      (Hesap.firma2, TeklifSonucu.kaybetti),
    ]) {
      await t.hesapDegistir(hesap.eposta);
      await t.bildirimdenAc(hesap, ihale, 'sonuc');
      await t.bekle(find.byType(SonucEtiketi));
      expect(
        t.widget<SonucEtiketi>(find.byType(SonucEtiketi)).sonuc,
        sonuc,
        reason: hesap.name,
      );
      if (hesap == Hesap.firma2) _izYok(await t.sayfadakiYazilar());
    }
  });
}

/// Ürün birden çoksa ilki seçilir, tek şart karşılanır, teklif gönderilir.
Future<void> _teklifYaz(WidgetTester t, String fiyat) async {
  final urun = t.state<FormFieldState<String>>(anahtar('hangiUrun'));
  if (urun.value == null) {
    await t.dokun(anahtar('hangiUrun'));
    await t.listedeSec(find.byType(DropdownMenuItem<String>));
  }
  await t.doldur('birimFiyat', fiyat);
  await t.doldur('teslimGunu', '10');
  await t.dokun(anahtar(true));
  await t.dokun(anahtar('gonder'));
}

void _izYok(String yazilar) {
  expect(yazilar, isNotEmpty);
  for (final iz in [_fiyat, 'Örnek Medikal']) {
    expect(yazilar, isNot(contains(iz)));
  }
}
