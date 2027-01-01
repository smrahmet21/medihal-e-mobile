import 'package:material_ui/material_ui.dart';

import '../core/tema.dart';
import '../models/hesap_durumu.dart';
import '../models/ihale_durumu.dart';
import '../models/teklif_sonucu.dart';

/// İhale durumu. Renk tek başına yetmez, durum yazıyla da belirtilir (docs/05 "Renkler").
class DurumEtiketi extends StatelessWidget {
  const DurumEtiketi(this.durum, {super.key});

  final IhaleDurumu durum;

  @override
  Widget build(BuildContext context) {
    final renkler = DurumRenkleri.of(context);
    return _Etiket(durum.ad, switch (durum) {
      IhaleDurumu.acik => renkler.acik,
      IhaleDurumu.yakinda => renkler.yakinda,
      IhaleDurumu.kapali => renkler.kapali,
      IhaleDurumu.iptal => renkler.iptal,
    });
  }
}

/// Teklifin sonucu. İptal edilen ihalede sonuç yerine bu yazar (docs/modules/bid.md "E22").
class SonucEtiketi extends StatelessWidget {
  const SonucEtiketi(this.sonuc, {this.ihaleIptal = false, super.key});

  final TeklifSonucu sonuc;
  final bool ihaleIptal;

  @override
  Widget build(BuildContext context) {
    final renkler = DurumRenkleri.of(context);
    if (ihaleIptal) return _Etiket('İhale iptal edildi', renkler.iptal);
    return _Etiket(sonuc.ad, switch (sonuc) {
      TeklifSonucu.bekliyor => renkler.yakinda,
      TeklifSonucu.kazandi => renkler.acik,
      TeklifSonucu.kaybetti => renkler.kapali,
    });
  }
}

/// Hesabın durumu, yalnızca yönetici görür (docs/modules/user-management.md "E26").
class HesapEtiketi extends StatelessWidget {
  const HesapEtiketi(this.durum, {super.key});

  final HesapDurumu durum;

  @override
  Widget build(BuildContext context) {
    final renkler = DurumRenkleri.of(context);
    return _Etiket(durum.ad, switch (durum) {
      HesapDurumu.beklemede => renkler.yakinda,
      HesapDurumu.onayli => renkler.acik,
      HesapDurumu.askida => renkler.iptal,
    });
  }
}

/// Gelen Teklifler listesinde seçilen teklif.
class KazananEtiketi extends StatelessWidget {
  const KazananEtiketi({super.key});

  @override
  Widget build(BuildContext context) =>
      _Etiket('Kazanan', DurumRenkleri.of(context).acik);
}

/// Listede bir kaydı öne çıkaran bilgi, örneğin "En düşük fiyat".
class BilgiEtiketi extends StatelessWidget {
  const BilgiEtiketi(this.metin, {super.key});

  final String metin;

  @override
  Widget build(BuildContext context) =>
      _Etiket(metin, DurumRenkleri.of(context).kapali);
}

/// Kullanıcıdan iş bekleyen kayıtlarda durumun yanında durur, örneğin "Sonuç bekliyor".
class UyariEtiketi extends StatelessWidget {
  const UyariEtiketi(this.metin, {super.key});

  final String metin;

  @override
  Widget build(BuildContext context) =>
      _Etiket(metin, DurumRenkleri.of(context).yakinda);
}

/// [renk], `kategori.renk` sütunundaki `#0F6B70` biçimindeki koddur.
class KategoriEtiketi extends StatelessWidget {
  const KategoriEtiketi({required this.ad, required this.renk, super.key});

  final String ad;
  final String renk;

  @override
  Widget build(BuildContext context) {
    final yazi = Renkler.koddan(renk);
    return _Etiket(ad, (zemin: yazi.withValues(alpha: 0.1), yazi: yazi));
  }
}

class _Etiket extends StatelessWidget {
  const _Etiket(this.metin, this.renk);

  final String metin;
  final EtiketRengi renk;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: renk.zemin,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        metin,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: renk.yazi, fontWeight: FontWeight.w700),
      ),
    );
  }
}
