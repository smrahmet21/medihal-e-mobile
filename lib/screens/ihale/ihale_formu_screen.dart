import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dogrulama.dart';
import '../../models/ihale.dart';
import '../../models/ihale_detayi.dart';
import '../../models/kategori.dart';
import '../../models/urun_turu.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/katalog_provider.dart';
import '../../widgets/bilgi_satiri.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/tarih_alani.dart';
import '../../widgets/uc_durum.dart';

/// E16: [ihaleId] verilmezse yeni ihale açılır.
class IhaleFormuScreen extends ConsumerStatefulWidget {
  const IhaleFormuScreen({this.ihaleId, super.key});

  final String? ihaleId;

  @override
  ConsumerState<IhaleFormuScreen> createState() => _IhaleFormuScreenState();
}

class _IhaleFormuScreenState extends ConsumerState<IhaleFormuScreen> {
  /// Kaydedince ihale yayınlanmış olabilir, sayfa kapanırken form yerinde kalsın diye saklanır.
  IhaleDetayi? _duzenlenen;

  @override
  Widget build(BuildContext context) {
    final id = widget.ihaleId;
    return Scaffold(
      appBar: AppBar(title: Text(id == null ? 'İhale aç' : 'İhaleyi düzenle')),
      body: id == null ? _yeni() : _duzenle(id),
    );
  }

  Widget _yeni() => UcDurum(
    durum: ref.watch(kategorilerProvider),
    yenile: () => ref.invalidate(kategorilerProvider),
    icerik: (kategoriler) => UcDurum(
      durum: ref.watch(urunTurleriProvider),
      yenile: () => ref.invalidate(urunTurleriProvider),
      icerik: (urunTurleri) =>
          _IhaleFormu(kategoriler: kategoriler, urunTurleri: urunTurleri),
    ),
  );

  Widget _duzenle(String id) {
    final dugmeler = ref.watch(ihaleDugmeleriProvider(id));
    return UcDurum(
      durum: ref.watch(ihaleDetayiProvider(id)),
      yenile: () => ref.invalidate(ihaleDetayiProvider(id)),
      icerik: (detay) {
        if (dugmeler.contains(IhaleDugmesi.duzenle)) _duzenlenen ??= detay;
        return switch (_duzenlenen) {
          null => const BosDurum(
            mesaj: 'Bu ihale düzenlenemez. İhaleyi yalnızca açan kurum, yayın tarihi gelmeden düzenleyebilir.', // G18
          ),
          final detay => _IhaleFormu(duzenlenen: detay),
        };
      },
    );
  }
}

class _IhaleFormu extends ConsumerStatefulWidget {
  const _IhaleFormu({
    this.kategoriler = const [],
    this.urunTurleri = const [],
    this.duzenlenen,
  });

  final List<Kategori> kategoriler;
  final List<UrunTuru> urunTurleri;
  final IhaleDetayi? duzenlenen;

  @override
  ConsumerState<_IhaleFormu> createState() => _IhaleFormuState();
}

class _IhaleFormuState extends ConsumerState<_IhaleFormu> {
  late final _ihale = widget.duzenlenen?.ihale;
  late final _baslik = TextEditingController(text: _ihale?.baslik);
  late final _aciklama = TextEditingController(text: _ihale?.aciklama);
  late final _miktar = TextEditingController(text: _ihale?.miktar.toString());
  late int? _kategoriId = _ihale?.kategoriId;
  late int? _urunTuruId = _ihale?.urunTuruId;
  late DateTime? _yayin = _ihale?.yayinTarihi;
  late DateTime? _son = _ihale?.sonTarih;
  late final _sartlar = [
    for (final sart in widget.duzenlenen?.sartlar ?? const <IhaleSarti>[])
      TextEditingController(text: sart.metin),
  ];

  // Yalnızca takvimin başlangıcı. Telefonun tarihi yanlışsa kaydı sunucu reddeder (G18).
  final _bugun = DateUtils.dateOnly(DateTime.now());

  @override
  void dispose() {
    for (final alan in [_baslik, _aciklama, _miktar, ..._sartlar]) {
      alan.dispose();
    }
    super.dispose();
  }

  Future<void> _kaydet() async {
    final duzenlenen = _ihale;
    final id = await ref.read(ihalelerimProvider.notifier).kaydet((
      baslik: _baslik.text.trim(),
      aciklama: _aciklama.text.trim(),
      kategoriId: _kategoriId!,
      urunTuruId: _urunTuruId!,
      miktar: int.parse(_miktar.text.trim()),
      yayinTarihi: _yayin!,
      sonTarih: _son!,
      sartlar: [for (final sart in _sartlar) sart.text.trim()],
    ), id: duzenlenen?.id);
    if (!mounted) return;
    if (duzenlenen != null) {
      // Form, İhale Detayı'nın üstünde açılmıştı.
      formuKapat(context, 'İhale kaydedildi.');
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('İhale açıldı.')));
      context.pushReplacement('/ihaleler/$id');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ihale = _ihale;
    final birim =
        ihale?.birim ??
        widget.urunTurleri
            .where((tur) => tur.id == _urunTuruId)
            .firstOrNull
            ?.birim;
    return FormSayfasi(
      gonderMetni: ihale == null ? 'İhaleyi aç' : 'İhaleyi kaydet',
      gonder: _kaydet,
      alanlar: [
        if (ihale == null)
          ..._urunSecimi()
        else
          _KilitliUrun(kategori: ihale.kategoriAdi, urun: ihale.urunAdi),
        TextFormField(
          key: const ValueKey('miktar'),
          controller: _miktar,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          validator: Dogrulama.miktar,
          decoration: InputDecoration(
            labelText: 'Miktar',
            helperText: 'Yalnızca rakam, en çok 1.000.000.',
            suffixText: birim,
          ),
        ),
        TextFormField(
          key: const ValueKey('baslik'),
          controller: _baslik,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          validator: Dogrulama.baslik,
          decoration: const InputDecoration(
            labelText: 'Başlık',
            helperText: '3-150 karakter.',
          ),
        ),
        TextFormField(
          key: const ValueKey('aciklama'),
          controller: _aciklama,
          textCapitalization: TextCapitalization.sentences,
          minLines: 3,
          maxLines: 10,
          validator: Dogrulama.aciklama,
          decoration: const InputDecoration(
            labelText: 'Açıklama',
            helperText: '10-2000 karakter.',
          ),
        ),
        TarihAlani(
          key: const ValueKey('yayinTarihi'),
          etiket: 'Yayın tarihi',
          ilkDeger: _yayin,
          enErken: _bugun,
          secildi: (tarih) => setState(() => _yayin = tarih),
          kontrol: (tarih) => tarih == null ? 'Yayın tarihini seçin.' : null,
        ),
        TarihAlani(
          key: const ValueKey('sonTarih'),
          etiket: 'Son tarih',
          ilkDeger: _son,
          enErken: switch (_yayin) {
            final yayin? when yayin.isAfter(_bugun) => yayin,
            _ => _bugun,
          },
          secildi: (tarih) => setState(() => _son = tarih),
          kontrol: (tarih) {
            if (tarih == null) return 'Son tarihi seçin.';
            return _yayin == null ? null : Dogrulama.tarihler(_yayin, tarih);
          },
        ),
        _Sartlar(_sartlar, key: const ValueKey('sartlar')),
      ],
    );
  }

  List<Widget> _urunSecimi() {
    final turler = [
      for (final tur in widget.urunTurleri)
        if (tur.aktif && tur.kategoriId == _kategoriId) tur,
    ];
    return [
      DropdownButtonFormField<int>(
        key: const ValueKey('kategori'),
        initialValue: _kategoriId,
        isExpanded: true,
        onChanged: (id) => setState(() {
          if (id == _kategoriId) return;
          _kategoriId = id;
          _urunTuruId = null; // G9
        }),
        validator: (id) => id == null ? 'Listeden bir kategori seçin.' : null,
        decoration: const InputDecoration(labelText: 'Kategori'),
        items: [
          for (final kategori in widget.kategoriler)
            if (kategori.aktif) // G3
              DropdownMenuItem(
                key: ValueKey(kategori.id),
                value: kategori.id,
                child: Text(kategori.ad),
              ),
        ],
      ),
      DropdownButtonFormField<int>(
        // Kategori değişince alan baştan kurulur, eski seçim görünmez.
        key: ValueKey('urun-$_kategoriId'),
        initialValue: _urunTuruId,
        isExpanded: true,
        onChanged: (id) => setState(() => _urunTuruId = id),
        validator: (id) => id == null ? 'Listeden istenen ürünü seçin.' : null,
        decoration: InputDecoration(
          labelText: 'İstenen ürün',
          helperText: _kategoriId == null ? 'Önce kategori seçin.' : null,
        ),
        items: [
          for (final tur in turler)
            DropdownMenuItem(
              key: ValueKey(tur.id),
              value: tur.id,
              child: Text(tur.ad),
            ),
        ],
      ),
    ];
  }
}

class _KilitliUrun extends StatelessWidget {
  const _KilitliUrun({required this.kategori, required this.urun});

  final String kategori;
  final String urun;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BilgiSatiri(etiket: 'Kategori', deger: kategori),
          BilgiSatiri(etiket: 'İstenen ürün', deger: urun),
          const Divider(height: 24),
          const Row(
            spacing: 8,
            children: [
              Icon(Icons.lock_outline, size: 20),
              Expanded(
                child: Text(
                  'Firmalara bildirim gittiği için değiştirilemez.', // G18
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Firmaların tek tek yanıtlayacağı şartlar (G23). Liste yerinde değiştirilir.
class _Sartlar extends StatefulWidget {
  const _Sartlar(this.sartlar, {super.key});

  static const enCok = 20;

  final List<TextEditingController> sartlar;

  @override
  State<_Sartlar> createState() => _SartlarState();
}

class _SartlarState extends State<_Sartlar> {
  final _silinenler = <TextEditingController>[];

  @override
  void dispose() {
    for (final sart in _silinenler) {
      sart.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sartlar = widget.sartlar;
    final tema = Theme.of(context);
    // Ekleme, silme ve sıralama da formda değişiklik sayılır, kapatırken sorulması gerekir.
    return FormField<int>(
      builder: (alan) {
        void degistir(VoidCallback islem) {
          islem();
          alan.didChange((alan.value ?? 0) + 1);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text('Şartlar', style: tema.textTheme.titleMedium),
            ),
            Text(
              'Firma her şart için karşılıyor veya karşılamıyor yanıtı verir. En çok ${_Sartlar.enCok} şart.',
              style: tema.textTheme.bodyMedium?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
            for (final (sira, sart) in sartlar.indexed)
              _SartAlani(
                key: ObjectKey(sart),
                no: sira + 1,
                metin: sart,
                yukari: sira == 0
                    ? null
                    : () => degistir(
                        () => sartlar
                          ..removeAt(sira)
                          ..insert(sira - 1, sart),
                      ),
                asagi: sira == sartlar.length - 1
                    ? null
                    : () => degistir(
                        () => sartlar
                          ..removeAt(sira)
                          ..insert(sira + 1, sart),
                      ),
                sil: () => degistir(() {
                  sartlar.removeAt(sira);
                  _silinenler.add(sart);
                }),
              ),
            OutlinedButton.icon(
              key: const ValueKey('sartEkle'),
              onPressed: sartlar.length >= _Sartlar.enCok
                  ? null
                  : () => degistir(() => sartlar.add(TextEditingController())),
              icon: const Icon(Icons.add),
              label: const Text('Şart ekle'),
            ),
          ],
        );
      },
    );
  }
}

class _SartAlani extends StatelessWidget {
  const _SartAlani({
    required this.no,
    required this.metin,
    required this.yukari,
    required this.asagi,
    required this.sil,
    super.key,
  });

  final int no;
  final TextEditingController metin;
  final VoidCallback? yukari;
  final VoidCallback? asagi;
  final VoidCallback sil;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          // Ekran okuyucu numarayı alanın ve düğmelerin adından okur.
          Expanded(child: ExcludeSemantics(child: Text('$no. şart'))),
          IconButton(
            tooltip: '$no. şartı yukarı taşı',
            onPressed: yukari,
            icon: const Icon(Icons.arrow_upward),
          ),
          IconButton(
            tooltip: '$no. şartı aşağı taşı',
            onPressed: asagi,
            icon: const Icon(Icons.arrow_downward),
          ),
          IconButton(
            tooltip: '$no. şartı sil',
            onPressed: sil,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      TextFormField(
        controller: metin,
        textCapitalization: TextCapitalization.sentences,
        minLines: 1,
        maxLines: 4,
        validator: Dogrulama.sart,
        decoration: InputDecoration(
          labelText: '$no. şartın metni',
          helperText: '3-300 karakter.',
        ),
      ),
    ],
  );
}
