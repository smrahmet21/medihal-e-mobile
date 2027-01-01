import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/hatalar.dart';
import '../../core/tema.dart';
import '../../core/yetkiler.dart';
import '../../models/ihale_durumu.dart';
import '../../models/teklif.dart';
import '../../providers/oturum_provider.dart';
import '../../providers/teklif_provider.dart';
import '../../widgets/alt_islemler.dart';
import '../../widgets/bilgi_satiri.dart';
import '../../widgets/bolum_karti.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/tehlikeli_dugme.dart';
import '../../widgets/uc_durum.dart';

/// E23. Kişinin göremeyeceği teklif, hiç yokmuş gibi "Teklif bulunamadı." der (G14).
class TeklifDetayScreen extends ConsumerWidget {
  const TeklifDetayScreen({required this.teklifId, super.key});

  final String teklifId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saglayici = teklifDetayiProvider(teklifId);
    final durum = ref.watch(saglayici);
    final teklif = durum.gosterilen?.teklif;
    final degistirebilir =
        teklif != null &&
        teklif.firmaId == ref.watch(kurulusIdProvider) &&
        teklif.ihaleDurumu == IhaleDurumu.acik && // G11
        ref.watch(yetkilerProvider).contains(Yetki.teklifVer);
    return Scaffold(
      appBar: AppBar(title: const Text('Teklif Detayı')),
      body: UcDurum(
        durum: durum,
        yenile: () => ref.invalidate(saglayici),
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
              child: _Icerik(detay, key: ValueKey('teklif-$teklifId')),
            ),
          ),
        ),
      ),
      bottomNavigationBar: degistirebilir
          ? _Islemler(teklif)
          : const AltIslemler(dugmeler: []),
    );
  }
}

class _Icerik extends StatelessWidget {
  const _Icerik(this.detay, {super.key});

  final TeklifDetayi detay;

  @override
  Widget build(BuildContext context) {
    final (:teklif, :yanitlar) = detay;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        BolumKarti(
          baslik: teklif.ihaleBasligi,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SonucEtiketi(
                teklif.sonuc,
                ihaleIptal: teklif.ihaleDurumu == IhaleDurumu.iptal,
              ),
              const SizedBox(height: 6),
              BilgiSatiri(etiket: 'Kurum', deger: teklif.kurumAdi),
              BilgiSatiri(
                etiket: 'Son tarih',
                deger: tarihYaz(teklif.sonTarih),
              ),
              TextButton(
                onPressed: () => context.push('/ihaleler/${teklif.ihaleId}'),
                child: const Text('İhaleyi aç'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BolumKarti(
          baslik: 'Teklif',
          child: Column(
            children: [
              BilgiSatiri(etiket: 'Firma', deger: teklif.firmaAdi),
              BilgiSatiri(etiket: 'Ürün', deger: teklif.urunAdi),
              BilgiSatiri(
                etiket: 'Miktar',
                deger: '${sayiYaz(teklif.miktar)} ${teklif.birim}',
              ),
              BilgiSatiri(etiket: 'Birim fiyat', deger: teklif.birimFiyatMetni),
              BilgiSatiri(etiket: 'Toplam', deger: paraYaz(teklif.toplamKurus)),
              BilgiSatiri(etiket: 'Teslim süresi', deger: teklif.teslimMetni),
              BilgiSatiri(etiket: 'Verildi', deger: zamanYaz(teklif.verildi)),
              if (teklif.guncellendi.isAfter(teklif.verildi))
                BilgiSatiri(
                  etiket: 'Güncellendi',
                  deger: zamanYaz(teklif.guncellendi),
                ),
            ],
          ),
        ),
        if (teklif.aciklama.isNotEmpty) ...[
          const SizedBox(height: 12),
          BolumKarti(baslik: 'Açıklama', child: Text(teklif.aciklama)),
        ],
        if (yanitlar.isNotEmpty) ...[
          const SizedBox(height: 12),
          BolumKarti(
            baslik: 'Şart yanıtları',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [for (final yanit in yanitlar) _Yanit(yanit)],
            ),
          ),
        ],
      ],
    );
  }
}

class _Yanit extends StatelessWidget {
  const _Yanit(this.yanit);

  final SartYaniti yanit;

  @override
  Widget build(BuildContext context) {
    final yazi = Theme.of(context).textTheme;
    final renkler = DurumRenkleri.of(context);
    final (metin, simge, renk) = yanit.karsiliyor
        ? ('Karşılıyor', Icons.check_circle_outline, renkler.acik.yazi)
        : ('Karşılamıyor', Icons.cancel_outlined, renkler.iptal.yazi);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Text('${yanit.sira}. ${yanit.sartMetni}'),
          Row(
            spacing: 6,
            children: [
              Icon(simge, size: 20, color: renk),
              Expanded(
                child: Text(
                  metin,
                  style: yazi.titleSmall?.copyWith(color: renk),
                ),
              ),
            ],
          ),
          if (yanit.aciklama.isNotEmpty)
            Text(yanit.aciklama, style: yazi.bodyMedium),
        ],
      ),
    );
  }
}

class _Islemler extends ConsumerStatefulWidget {
  const _Islemler(this.teklif);

  final Teklif teklif;

  @override
  ConsumerState<_Islemler> createState() => _IslemlerState();
}

class _IslemlerState extends ConsumerState<_Islemler> {
  var _geriCekiliyor = false;

  Future<void> _duzenle() async {
    final geriCekildi = await context.push<bool>(
      '/ihaleler/${widget.teklif.ihaleId}/teklif',
    );
    // Form içinden geri çekildiyse gösterecek teklif kalmadı.
    if (geriCekildi == true && mounted) Navigator.pop(context);
  }

  Future<void> _geriCek() async {
    if (!await teklifGeriCekmeOnayi.sor(context) || !mounted) return;
    setState(() => _geriCekiliyor = true);
    try {
      await ref
          .read(tekliflerimProvider.notifier)
          .geriCek(widget.teklif.ihaleId);
      if (mounted) formuKapat(context, 'Teklifiniz geri çekildi.');
    } on UygulamaHatasi catch (hata) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(hata.mesaj)));
      setState(() => _geriCekiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) => AltIslemler(
    dugmeler: [
      FilledButton(
        onPressed: _geriCekiliyor ? null : _duzenle,
        child: const Text('Düzenle'),
      ),
      TehlikeliDugme(
        onPressed: _geriCekiliyor ? null : _geriCek,
        child: const Text('Geri çek'),
      ),
    ],
  );
}
