import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/ihale_detayi.dart';
import 'package:medihale_mobil/widgets/form_sayfasi.dart';
import 'package:medihale_mobil/widgets/hata_kutusu.dart';
import 'package:medihale_mobil/widgets/tehlikeli_dugme.dart';
import 'package:medihale_mobil/widgets/teklif_karti.dart';

import 'ortak.dart';

/// Herkesin kendi hesabına ait ekranlar. Denetçi yalnızca bunlarda bir şey değiştirir.
const _kisisel = {
  '/bildirimler',
  '/profil/duzenle',
  '/ayarlar',
  '/ayarlar/sifre',
};

void main() {
  akis('denetçi teklifi ancak kapanınca görür, bir şey değiştiremez', (
    t,
  ) async {
    final ihale = await ihaleAc(sartlar: ['Steril olmalı.'], son: 0);
    final teklifId = await teklifVer(Hesap.firma1, ihale, 7319);

    // Açık ihalede teklif de sayısı da görünmez (G25).
    await t.girisYap(Hesap.denetci.eposta);
    await t.dokun(anahtar('/ihaleler'));
    await t.listedeDokun(anahtar(ihale.id));
    await t.bekle(detay(ihale));
    expect(anahtar('teklifSayisi'), findsNothing);
    expect(anahtar(IhaleDugmesi.kazananSec), findsNothing);
    await t.ac('/ihaleler/${ihale.id}/teklifler');
    await t.bekle(anahtar('engel'));
    expect(find.byType(TeklifKarti), findsNothing);
    final yazilar = await t.sayfadakiYazilar();
    for (final iz in ['73,19', 'Örnek Medikal']) {
      expect(yazilar, isNot(contains(iz)));
    }

    await kapat(ihale);
    await t.hesapDegistir(Hesap.denetci.eposta);
    await t.ac('/ihaleler/${ihale.id}');
    await t.dokun(anahtar(IhaleDugmesi.teklifleriGor));
    await t.dokun(anahtar(teklifId));
    await t.bekle(anahtar('teklif-$teklifId'));
    expect(await t.sayfadakiYazilar(), contains('73,19'));

    // Açabildiği hiçbir ekranda değiştirme düğmesi yoktur.
    final yetkiler = {
      for (final satir
          in await servis
              .from('rol_yetki')
              .select('yetki_kodu')
              .eq('rol_kodu', 'denetci'))
        satir['yetki_kodu'] as String,
    };
    final firmaId = await kurulusId(Hesap.firma1, 'firma');
    final adresler = [
      for (final kalip in adresYetkileri.keys)
        if (!_kisisel.contains(kalip) && adresAcikMi(kalip, yetkiler))
          kalip.replaceFirst(':id', switch (kalip.split('/')[1]) {
            'firmalar' => firmaId,
            'teklifler' => teklifId,
            _ => ihale.id,
          }),
    ];
    expect(adresler, hasLength(greaterThan(8)));
    for (final adres in adresler) {
      await t.sekmelereDon();
      await t.ac(adres);
      await t.yuklensin();
      expect(find.byType(HataKutusu), findsNothing, reason: adres);
      for (final tur in [
        FilledButton,
        FloatingActionButton,
        TehlikeliDugme,
        Switch,
        FormSayfasi,
      ]) {
        expect(find.byType(tur), findsNothing, reason: '$adres, $tur');
      }
    }
  });
}
