import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/dogrulama.dart';
import '../../core/tema.dart';
import '../../models/ihale.dart';
import '../../models/ihale_durumu.dart';
import '../../models/teklif.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/teklif_provider.dart';
import '../../providers/urun_provider.dart';
import '../../widgets/aralik_karti.dart';
import '../../widgets/bilgi_satiri.dart';
import '../../widgets/bolum_karti.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/secim_alani.dart';
import '../../widgets/uc_durum.dart';

/// E21: firma daha önce teklif verdiyse form dolu açılır.
class TeklifFormuScreen extends ConsumerStatefulWidget {
  const TeklifFormuScreen({required this.ihaleId, super.key});

  final String ihaleId;

  @override
  ConsumerState<TeklifFormuScreen> createState() => _TeklifFormuScreenState();
}

class _TeklifFormuScreenState extends ConsumerState<TeklifFormuScreen> {
  /// Gönderince veri yenilenir, sayfa kapanırken form ve yazılanlar yerinde kalsın diye saklanır.
  TeklifFormuVerisi? _acilan;

  @override
  Widget build(BuildContext context) {
    final saglayici = teklifFormuProvider(widget.ihaleId);
    final durum = ref.watch(saglayici);
    if (durum.gosterilen case final veri? when _verilebilir(veri)) {
      _acilan ??= veri;
    }
    final acilan = _acilan;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          acilan?.teklif == null ? 'Teklif ver' : 'Teklifimi düzenle',
        ),
      ),
      body: acilan != null
          ? _TeklifFormu(acilan)
          : UcDurum(
              durum: durum,
              yenile: () => ref
                ..invalidate(urunlerimProvider)
                ..invalidate(ihaleDetayiProvider(widget.ihaleId))
                ..invalidate(saglayici),
              icerik: (veri) => veri.ihale.ihale.durum == IhaleDurumu.acik
                  ? BosDurum(
                      mesaj:
                          'Teklif vermek için bu alanda ürün ekleyin.', // G10
                      dugme: OutlinedButton(
                        onPressed: () => context.push('/urunlerim/yeni'),
                        child: const Text('Ürün ekle'),
                      ),
                    )
                  : const BosDurum(
                      mesaj: 'Teklif yalnızca ihale açıkken verilebilir, değiştirilebilir veya geri çekilebilir.', // G11
                    ),
            ),
    );
  }

  bool _verilebilir(TeklifFormuVerisi veri) =>
      veri.ihale.ihale.durum == IhaleDurumu.acik && veri.urunler.isNotEmpty;
}

class _TeklifFormu extends ConsumerStatefulWidget {
  const _TeklifFormu(this.veri);

  final TeklifFormuVerisi veri;

  @override
  ConsumerState<_TeklifFormu> createState() => _TeklifFormuState();
}

class _TeklifFormuState extends ConsumerState<_TeklifFormu> {
  late final _ihale = widget.veri.ihale.ihale;
  late final _verilen = widget.veri.teklif?.teklif;
  late String? _urunId = switch (widget.veri.urunler) {
    // Tek seçenek varsa sorulmaz.
    [final tek] => tek.id,
    final urunler =>
      urunler.where((urun) => urun.id == _verilen?.urunId).firstOrNull?.id,
  };
  late final _fiyat = TextEditingController(
    text: switch (_verilen) {
      null => null,
      final teklif => tutarYaz(teklif.birimFiyatKurus),
    },
  );
  late final _teslim = TextEditingController(
    text: _verilen?.teslimGunu.toString(),
  );
  late final _aciklama = TextEditingController(text: _verilen?.aciklama);
  late final _yanitlar = [
    for (final sart in widget.veri.ihale.sartlar)
      _Yanit(
        sart,
        widget.veri.teklif?.yanitlar
            .where((yanit) => yanit.sartId == sart.id)
            .firstOrNull,
      ),
  ];

  @override
  void dispose() {
    for (final alan in [_fiyat, _teslim, _aciklama]) {
      alan.dispose();
    }
    for (final yanit in _yanitlar) {
      yanit.aciklama.dispose();
    }
    super.dispose();
  }

  Future<void> _gonder() async {
    await ref.read(tekliflerimProvider.notifier).ver(_ihale.id, (
      urunId: _urunId!,
      birimFiyatKurus: paraOku(_fiyat.text),
      teslimGunu: int.parse(_teslim.text.trim()),
      aciklama: _aciklama.text.trim(),
      yanitlar: [
        for (final yanit in _yanitlar)
          (
            sartId: yanit.sart.id,
            karsiliyor: yanit.karsiliyor!,
            aciklama: yanit.aciklama.text.trim(),
          ),
      ],
    ));
    if (mounted) {
      formuKapat(
        context,
        _verilen == null ? 'Teklifiniz verildi.' : 'Teklifiniz güncellendi.',
      );
    }
  }

  Future<void> _geriCek() async {
    await ref.read(tekliflerimProvider.notifier).geriCek(_ihale.id);
    // Teklif Detayı da bu sonuçla kapanır, gösterecek teklif kalmadı.
    if (mounted) formuKapat(context, 'Teklifiniz geri çekildi.', sonuc: true);
  }

  @override
  Widget build(BuildContext context) {
    final aralik = teklifAraligiProvider(_ihale.id);
    return FormSayfasi(
      gonderMetni: _verilen == null ? 'Teklifi gönder' : 'Teklifi güncelle',
      gonder: _gonder,
      ikinciIslem: _verilen == null
          ? null
          : (
              metin: 'Teklifi geri çek',
              onay: teklifGeriCekmeOnayi,
              calistir: _geriCek,
            ),
      ust: BolumKarti(
        baslik: _ihale.baslik,
        child: Column(
          children: [
            BilgiSatiri(etiket: 'İstenen ürün', deger: _ihale.urunAdi),
            BilgiSatiri(etiket: 'Miktar', deger: _ihale.miktarMetni),
            BilgiSatiri(etiket: 'Son tarih', deger: tarihYaz(_ihale.sonTarih)),
          ],
        ),
      ),
      alanlar: [
        AralikKarti(
          durum: ref.watch(aralik),
          ihale: _ihale,
          yenile: () => ref.invalidate(aralik),
        ),
        DropdownButtonFormField<String>(
          key: const ValueKey('hangiUrun'),
          initialValue: _urunId,
          isExpanded: true,
          onChanged: (id) => _urunId = id,
          validator: (id) => id == null ? 'Listeden bir ürün seçin.' : null,
          decoration: const InputDecoration(labelText: 'Hangi ürünle?'),
          items: [
            for (final urun in widget.veri.urunler)
              DropdownMenuItem(
                value: urun.id,
                child: Text(urun.ad, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
        TextFormField(
          key: const ValueKey('birimFiyat'),
          controller: _fiyat,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          validator: Dogrulama.birimFiyat,
          decoration: InputDecoration(
            labelText: 'Birim fiyat',
            helperText: 'Örneğin 48,50. Binlik ayırıcı kullanmayın.',
            suffixText: 'TL / ${_ihale.birim}',
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _fiyat,
          builder: (_, yazilan, _) => _FiyatOzeti(
            ihale: _ihale,
            // Yazarken "48," gibi yarım değerde hata çıkmaz, yalnızca toplam gizlenir.
            kurus: Dogrulama.birimFiyat(yazilan.text) == null
                ? paraOku(yazilan.text)
                : null,
            uyari: ref.watch(aralik).value?.uyari,
          ),
        ),
        TextFormField(
          key: const ValueKey('teslimGunu'),
          controller: _teslim,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          validator: Dogrulama.teslimGunu,
          decoration: const InputDecoration(
            labelText: 'Teslim süresi',
            helperText: '1-365 gün.',
            suffixText: 'gün',
          ),
        ),
        TextFormField(
          controller: _aciklama,
          textCapitalization: TextCapitalization.sentences,
          minLines: 2,
          maxLines: 8,
          validator: Dogrulama.teklifAciklamasi,
          decoration: const InputDecoration(
            labelText: 'Açıklama',
            helperText: 'İsteğe bağlı, en çok 1000 karakter.',
          ),
        ),
        for (final yanit in _yanitlar) _SartAlani(yanit),
        Text(
          'Teklifinizi diğer firmalar hiçbir zaman, kurum ise ${tarihYaz(_ihale.sonTarih)} günü '
          'bitene kadar göremez.', // G14, G15
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

/// Formdaki bir şartın o anki yanıtı. Ön seçim yoktur (G23).
class _Yanit {
  _Yanit(this.sart, SartYaniti? verilen)
    : karsiliyor = verilen?.karsiliyor,
      aciklama = TextEditingController(text: verilen?.aciklama);

  final IhaleSarti sart;
  final TextEditingController aciklama;
  bool? karsiliyor;
}

class _SartAlani extends StatelessWidget {
  const _SartAlani(this.yanit);

  final _Yanit yanit;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final no = yanit.sart.sira;
    return BolumKarti(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          // Ayrı okunmasaydı ekran okuyucu şartı açıklama alanının adına eklerdi.
          Semantics(
            container: true,
            child: Text(
              '$no. ${yanit.sart.metin}',
              style: tema.textTheme.titleSmall,
            ),
          ),
          SecimAlani<bool>(
            secili: yanit.karsiliyor,
            onChanged: (karsiliyor) => yanit.karsiliyor = karsiliyor,
            bosMesaji: 'Karşılıyor veya Karşılamıyor seçin.',
            secenekler: const [
              (deger: true, baslik: 'Karşılıyor', aciklama: null),
              (deger: false, baslik: 'Karşılamıyor', aciklama: null),
            ],
          ),
          TextFormField(
            controller: yanit.aciklama,
            textCapitalization: TextCapitalization.sentences,
            minLines: 1,
            maxLines: 4,
            validator: Dogrulama.sartAciklamasi,
            decoration: InputDecoration(
              labelText: '$no. şart için açıklama',
              helperText: 'İsteğe bağlı, en çok 300 karakter.',
            ),
          ),
        ],
      ),
    );
  }
}

/// Fiyatın altındaki toplam ve aralık uyarısı.
class _FiyatOzeti extends StatelessWidget {
  const _FiyatOzeti({
    required this.ihale,
    required this.kurus,
    required this.uyari,
  });

  final Ihale ihale;
  final int? kurus;
  final String? Function(int birimFiyatKurus)? uyari;

  @override
  Widget build(BuildContext context) {
    final kurus = this.kurus;
    if (kurus == null) return const SizedBox.shrink();
    final renk = DurumRenkleri.of(context).yakinda;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            '${ihale.miktarMetni} × ${paraYaz(kurus)} = ${paraYaz(ihale.miktar * kurus)}', // K3
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (uyari?.call(kurus) case final uyari?)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: renk.zemin,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(uyari, style: TextStyle(color: renk.yazi)),
            ),
        ],
      ),
    );
  }
}
