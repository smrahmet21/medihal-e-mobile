import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/screens/giris/hesap_durumu_screen.dart';

import 'ortak.dart';

void main() {
  akis('kayıt olan kurum bekler, yönetici onaylar, ihale açar', (t) async {
    final eposta = geciciEposta();
    final bilgi = kayitBilgisi('kurum');
    final kurulus = bilgi['kurulus_adi'] as String;
    addTearDown(() async {
      final acilan = await servis
          .from('profil')
          .select('id')
          .eq('eposta', eposta)
          .maybeSingle();
      if (acilan != null) await hesapSil(acilan['id'] as String);
      await servis.from('islem_kaydi').delete().like('aciklama', '$kurulus%');
    });

    await t.dokun(anahtar('kayitOl'));
    await t.dokun(anahtar(Rol.kurum));
    await t.doldur('adSoyad', bilgi['ad_soyad'] as String);
    await t.doldur('kurulusAdi', kurulus);
    await t.doldur('vergiNo', bilgi['vergi_no'] as String);
    await t.sec('sehir', 1);
    await t.doldur('eposta', eposta);
    await t.doldur('sifre', ornekSifre);
    await t.doldur('sifreTekrar', ornekSifre);
    await t.dokun(anahtar('gonder'));

    // Onay gelmeden Yenile de bu ekrandan çıkarmaz (G20).
    await t.dokun(anahtar('yenile'));
    await t.bekle(find.byType(SnackBar));
    expect(find.byType(HesapDurumuScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await t.dokun(anahtar('cikis'));

    final id =
        (await servis
                .from('profil')
                .select('id')
                .eq('eposta', eposta)
                .single())['id']
            as String;
    await t.girisYap(Hesap.yonetici.eposta);
    await t.dokun(anahtar('/yonetim/kullanicilar'));
    await t.listedeDokun(anahtar(id));
    await t.dokun(anahtar('hesabiOnayla'));
    await t.dokun(anahtar('onay'));
    await t.bekle(anahtar('askiyaAl'));

    await t.hesapDegistir(eposta);
    final ihale = await t.ihaleAcEkrandan();
    final satir = await servis
        .from('ihale')
        .select('kurum(ad)')
        .eq('id', ihale.id)
        .single();
    expect(satir, {
      'kurum': {'ad': kurulus},
    });
  });
}
