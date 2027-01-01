import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dogrulama.dart';
import '../../models/kategori.dart';
import '../../models/urun.dart';
import '../../providers/katalog_provider.dart';
import '../../providers/urun_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/uc_durum.dart';

/// E20: [urunId] verilmezse yeni ürün eklenir.
class UrunFormuScreen extends ConsumerStatefulWidget {
  const UrunFormuScreen({this.urunId, super.key});

  final String? urunId;

  @override
  ConsumerState<UrunFormuScreen> createState() => _UrunFormuScreenState();
}

class _UrunFormuScreenState extends ConsumerState<UrunFormuScreen> {
  /// Silinen ürün listeden hemen düşer, sayfa kapanırken form yerinde kalsın diye saklanır.
  Urun? _urun;

  @override
  Widget build(BuildContext context) {
    final id = widget.urunId;
    final kategoriler = ref.watch(kategorilerProvider);
    final urunler = id == null ? null : ref.watch(urunlerimProvider);
    return Scaffold(
      appBar: AppBar(title: Text(id == null ? 'Ürün ekle' : 'Ürünü düzenle')),
      body: UcDurum(
        durum: kategoriler,
        yenile: () => ref.invalidate(kategorilerProvider),
        icerik: (kategoriler) => urunler == null
            ? _UrunFormu(kategoriler: kategoriler)
            : UcDurum(
                durum: urunler,
                yenile: () => ref.invalidate(urunlerimProvider),
                icerik: (urunler) {
                  final urun = _urun ??= urunler
                      .where((urun) => urun.id == id)
                      .firstOrNull;
                  return urun == null
                      ? const BosDurum(
                          mesaj: 'Bu ürün bulunamadı. Silinmiş olabilir.',
                        )
                      : _UrunFormu(kategoriler: kategoriler, urun: urun);
                },
              ),
      ),
    );
  }
}

class _UrunFormu extends ConsumerStatefulWidget {
  const _UrunFormu({required this.kategoriler, this.urun});

  final List<Kategori> kategoriler;
  final Urun? urun;

  @override
  ConsumerState<_UrunFormu> createState() => _UrunFormuState();
}

class _UrunFormuState extends ConsumerState<_UrunFormu> {
  late final _ad = TextEditingController(text: widget.urun?.ad);
  late final _aciklama = TextEditingController(text: widget.urun?.aciklama);
  late int? _kategoriId = widget.urun?.kategori.id;

  @override
  void dispose() {
    _ad.dispose();
    _aciklama.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    await ref
        .read(urunlerimProvider.notifier)
        .kaydet(
          id: widget.urun?.id,
          kategoriId: _kategoriId!,
          ad: _ad.text.trim(),
          aciklama: _aciklama.text.trim(),
        );
    if (mounted) formuKapat(context, 'Ürün kaydedildi.');
  }

  Future<void> _sil(Urun urun) async {
    await ref.read(urunlerimProvider.notifier).sil(urun.id);
    if (mounted) formuKapat(context, 'Ürün silindi.');
  }

  @override
  Widget build(BuildContext context) {
    final urun = widget.urun;
    return FormSayfasi(
      gonderMetni: 'Ürünü kaydet',
      gonder: _kaydet,
      ikinciIslem: urun == null
          ? null
          : (
              metin: 'Ürünü sil',
              onay: OnayPenceresi(
                baslik: 'Ürün silinsin mi?',
                mesaj:
                    '“${urun.ad}” ürünlerinizden kaldırılır. Bu işlem geri alınamaz.',
                onayMetni: 'Sil',
              ),
              calistir: () => _sil(urun),
            ),
      alanlar: [
        DropdownButtonFormField<int>(
          initialValue: _kategoriId,
          isExpanded: true,
          onChanged: (id) => _kategoriId = id,
          validator: (id) => id == null ? 'Listeden bir kategori seçin.' : null,
          decoration: const InputDecoration(labelText: 'Kategori'),
          items: [
            for (final kategori in widget.kategoriler)
              if (kategori.aktif || kategori.id == urun?.kategori.id)
                DropdownMenuItem(value: kategori.id, child: Text(kategori.ad)),
          ],
        ),
        TextFormField(
          controller: _ad,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          validator: Dogrulama.urunAdi,
          decoration: const InputDecoration(
            labelText: 'Ürün adı',
            helperText: '2-120 karakter.',
          ),
        ),
        TextFormField(
          controller: _aciklama,
          textCapitalization: TextCapitalization.sentences,
          minLines: 3,
          maxLines: 8,
          validator: Dogrulama.urunAciklamasi,
          decoration: const InputDecoration(
            labelText: 'Açıklama',
            helperText: 'En çok 500 karakter.',
          ),
        ),
      ],
    );
  }
}
