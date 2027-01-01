import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/dogrulama.dart';
import '../../core/hatalar.dart';
import '../../core/tema.dart';
import '../../models/ihale.dart';
import '../../models/ihale_detayi.dart';
import '../../models/ihale_durumu.dart';
import '../../models/teklif_sonucu.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/urun_provider.dart';
import '../../widgets/bilgi_satiri.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/neden_penceresi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/tehlikeli_dugme.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/urun_gorseli.dart';

/// E06
class IhaleDetayScreen extends ConsumerWidget {
  const IhaleDetayScreen({required this.ihaleId, super.key});

  final String ihaleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saglayici = ihaleDetayiProvider(ihaleId);
    final durum = ref.watch(saglayici);
    final dugmeler = durum.gosterilir
        ? ref.watch(ihaleDugmeleriProvider(ihaleId))
        : const <IhaleDugmesi>{};

    // Detay, firmanın ürünlerini de okur. Hata ondan geldiyse yalnızca detayı yenilemek yetmez.
    void yenile() => ref
      ..invalidate(urunlerimProvider)
      ..invalidate(saglayici);

    return Scaffold(
      appBar: AppBar(
        title: const Text('İhale Detayı'),
        actions: [
          if (dugmeler.contains(IhaleDugmesi.takip)) _TakipDugmesi(ihaleId),
        ],
      ),
      bottomNavigationBar: durum.gosterilir
          ? _Islemler(ihaleId: ihaleId, dugmeler: dugmeler)
          : null,
      body: UcDurum(
        durum: durum,
        yenile: yenile,
        icerik: (detay) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(saglayici);
            try {
              await ref.read(saglayici.future);
            } on UygulamaHatasi {
              // Sağlayıcı hata durumuna geçti, mesajı UcDurum gösterir.
            }
          },
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _Icerik(detay),
            ),
          ),
        ),
      ),
    );
  }
}

class _Icerik extends StatelessWidget {
  const _Icerik(this.detay);

  final IhaleDetayi detay;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ihale = detay.ihale;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (ihale.iptalNedeni case final neden?) ...[
          _IptalKutusu(neden),
          const SizedBox(height: 16),
        ],
        UrunGorseli(
          gorsel: ihale.gorsel,
          renk: ihale.kategoriRengi,
          yukseklik: 180,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            DurumEtiketi(ihale.durum),
            KategoriEtiketi(ad: ihale.kategoriAdi, renk: ihale.kategoriRengi),
          ],
        ),
        const SizedBox(height: 8),
        // Kullanıcının yazdığı her metin yalnızca Text ile gösterilir. G6
        Text(ihale.baslik, style: tema.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          '${ihale.kurumAdi}, ${ihale.sehirAdi}',
          style: tema.textTheme.bodyMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        if (detay.teklifSonucu case final sonuc?
            when ihale.durum == IhaleDurumu.kapali)
          _Kart(
            baslik: 'Teklifinizin sonucu',
            child: Text(sonuc.ad, style: _sonucBicimi(context, sonuc)),
          ),
        if (detay.teklifSayisi case final sayi?)
          _Kart(
            baslik: 'Teklifler',
            child: Text(
              sayi > 0
                  ? '$sayi teklif verildi'
                  : ihale.durum == IhaleDurumu.acik
                  ? 'Henüz teklif verilmedi'
                  : 'Teklif verilmedi',
            ),
          ),
        _Kart(
          child: Column(
            children: [
              BilgiSatiri(etiket: 'İstenen ürün', deger: ihale.urunAdi),
              BilgiSatiri(etiket: 'Miktar', deger: ihale.miktarMetni),
              BilgiSatiri(
                etiket: 'Yayın tarihi',
                deger: tarihYaz(ihale.yayinTarihi),
              ),
              BilgiSatiri(etiket: 'Son tarih', deger: tarihYaz(ihale.sonTarih)),
              if (ihale.durum == IhaleDurumu.acik)
                BilgiSatiri(etiket: 'Kalan süre', deger: ihale.zamanMetni),
            ],
          ),
        ),
        _Kart(baslik: 'Açıklama', child: Text(ihale.aciklama)),
        _Kart(
          baslik: 'Şartlar',
          child: detay.sartlar.isEmpty
              ? const Text('Bu ihalenin ek şartı yok.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    for (final sart in detay.sartlar)
                      Text('${sart.sira}. ${sart.metin}'),
                  ],
                ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.forum_outlined),
            title: Text('Sorular (${detay.soruSayisi})'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/ihaleler/${ihale.id}/sorular'),
          ),
        ),
      ],
    );
  }

  TextStyle? _sonucBicimi(BuildContext context, TeklifSonucu sonuc) {
    final renkler = DurumRenkleri.of(context);
    return Theme.of(context).textTheme.titleMedium?.copyWith(
      color: switch (sonuc) {
        TeklifSonucu.kazandi => renkler.acik.yazi,
        TeklifSonucu.bekliyor => renkler.yakinda.yazi,
        TeklifSonucu.kaybetti => renkler.kapali.yazi,
      },
    );
  }
}

class _Kart extends StatelessWidget {
  const _Kart({required this.child, this.baslik});

  final String? baslik;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (baslik case final baslik?)
              Semantics(
                header: true,
                child: Text(
                  baslik,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            child,
          ],
        ),
      ),
    ),
  );
}

class _IptalKutusu extends StatelessWidget {
  const _IptalKutusu(this.neden);

  final String neden;

  @override
  Widget build(BuildContext context) {
    final renk = DurumRenkleri.of(context).iptal;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: renk.zemin,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'Bu ihale iptal edildi. Nedeni: $neden',
        style: TextStyle(color: renk.yazi),
      ),
    );
  }
}

class _TakipDugmesi extends ConsumerStatefulWidget {
  const _TakipDugmesi(this.ihaleId);

  final String ihaleId;

  @override
  ConsumerState<_TakipDugmesi> createState() => _TakipDugmesiState();
}

class _TakipDugmesiState extends ConsumerState<_TakipDugmesi> {
  var _kaydediliyor = false;

  Future<void> _degistir() async {
    final mesajlar = ScaffoldMessenger.of(context);
    setState(() => _kaydediliyor = true);
    try {
      await ref.read(takipProvider(widget.ihaleId).notifier).degistir();
    } on UygulamaHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final takipte = ref.watch(takipProvider(widget.ihaleId));
    return IconButton(
      tooltip: takipte ? 'Takibi bırak' : 'Takip et',
      onPressed: _kaydediliyor ? null : _degistir,
      // Kaydedilirken de yeni hali okunaklı kalır.
      disabledColor: Theme.of(context).appBarTheme.foregroundColor,
      icon: Icon(takipte ? Icons.bookmark : Icons.bookmark_border),
    );
  }
}

/// Sayfanın altında sabit duran düğmeler.
class _Islemler extends ConsumerStatefulWidget {
  const _Islemler({required this.ihaleId, required this.dugmeler});

  final String ihaleId;
  final Set<IhaleDugmesi> dugmeler;

  @override
  ConsumerState<_Islemler> createState() => _IslemlerState();
}

class _IslemlerState extends ConsumerState<_Islemler> {
  var _siliniyor = false;

  Ihale get _ihale =>
      ref.read(ihaleDetayiProvider(widget.ihaleId)).requireValue.ihale;

  Future<void> _sil() async {
    final onay = await OnayPenceresi(
      baslik: 'İhale silinsin mi?',
      mesaj: '“${_ihale.baslik}” ihalesi silinir. Bu işlem geri alınamaz.',
      onayMetni: 'Sil',
    ).sor(context);
    if (!onay || !mounted) return;

    setState(() => _siliniyor = true);
    try {
      await ref.read(ihalelerimProvider.notifier).sil(widget.ihaleId);
      if (mounted) formuKapat(context, 'İhale silindi.');
    } on UygulamaHatasi catch (hata) {
      if (mounted) _bildir(hata.mesaj);
    } finally {
      if (mounted) setState(() => _siliniyor = false);
    }
  }

  Future<void> _iptalEt() async {
    final iptalEdildi = await NedenPenceresi(
      baslik: 'İhale iptal edilsin mi?',
      mesaj: 'Bu işlem geri alınamaz. Teklif tutarlarını göremezsiniz.',
      etiket: 'İptal nedeni',
      yardim: '10-500 karakter. İhaleyi gören herkes okur.',
      kontrol: Dogrulama.iptalNedeni,
      onayMetni: 'İhaleyi iptal et',
      gonder: (neden) => ref
          .read(ihalelerimProvider.notifier)
          .iptalEt(widget.ihaleId, neden: neden),
    ).sor(context);
    if (iptalEdildi && mounted) _bildir('İhale iptal edildi.');
  }

  void _bildir(String mesaj) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mesaj)));

  @override
  Widget build(BuildContext context) {
    if (widget.dugmeler.every((dugme) => dugme == IhaleDugmesi.takip)) {
      // Düğme yokken de içerik telefonun gezinme çubuğunun üstünde biter.
      return const SafeArea(child: SizedBox.shrink());
    }
    final adres = '/ihaleler/${widget.ihaleId}';
    void git(String yol) => context.push(yol);

    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (widget.dugmeler.contains(IhaleDugmesi.urunEkle))
                const Text('Teklif vermek için bu alanda ürün ekleyin.'), // G10
              // Yan yana sığmayan düğmeler alt alta geçer.
              OverflowBar(
                spacing: 12,
                overflowSpacing: 8,
                overflowAlignment: OverflowBarAlignment.center,
                children: [
                  for (final dugme in widget.dugmeler)
                    ?switch (dugme) {
                      IhaleDugmesi.takip => null,
                      IhaleDugmesi.teklifVer => FilledButton(
                        onPressed: () => git('$adres/teklif'),
                        child: const Text('Teklif ver'),
                      ),
                      IhaleDugmesi.teklifiDuzenle => FilledButton(
                        onPressed: () => git('$adres/teklif'),
                        child: const Text('Teklifimi düzenle'),
                      ),
                      IhaleDugmesi.urunEkle => FilledButton(
                        onPressed: () => git('/urunlerim/yeni'),
                        child: const Text('Ürün ekle'),
                      ),
                      IhaleDugmesi.duzenle => FilledButton(
                        onPressed: _siliniyor
                            ? null
                            : () =>
                                  git('/ihalelerim/${widget.ihaleId}/duzenle'),
                        child: const Text('Düzenle'),
                      ),
                      IhaleDugmesi.sil => TehlikeliDugme(
                        onPressed: _siliniyor ? null : _sil,
                        child: const Text('Sil'),
                      ),
                      IhaleDugmesi.iptalEt => TehlikeliDugme(
                        onPressed: _iptalEt,
                        child: const Text('İhaleyi iptal et'),
                      ),
                      IhaleDugmesi.teklifleriGor => OutlinedButton(
                        onPressed: () => git('$adres/teklifler'),
                        child: const Text('Teklifleri gör'),
                      ),
                      IhaleDugmesi.kazananSec => FilledButton(
                        onPressed: () => git('$adres/kazanan'),
                        child: const Text('Kazananı seç'),
                      ),
                    },
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
