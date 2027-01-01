import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dogrulama.dart';
import '../../core/tema.dart';
import '../../models/kategori.dart';
import '../../models/urun_turu.dart';
import '../../providers/katalog_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/urun_gorseli.dart';

/// E28. Silme yoktur: eski ihale ve ürünler kategorisiz kalırdı.
class KategorilerScreen extends ConsumerWidget {
  const KategorilerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void yenile() => ref
      ..invalidate(kategorilerProvider)
      ..invalidate(urunTurleriProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kategoriler ve Ürün Türleri')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => formuAlttanAc(context, const _KategoriFormu()),
        icon: const Icon(Icons.add),
        label: const Text('Kategori ekle'),
      ),
      body: UcDurum(
        durum: ref.watch(kategorilerProvider),
        yenile: yenile,
        bosMu: (kategoriler) => kategoriler.isEmpty,
        bosDurum: const BosDurum(mesaj: 'Henüz kategori eklenmedi.'),
        icerik: (kategoriler) => UcDurum(
          durum: ref.watch(urunTurleriProvider),
          yenile: yenile,
          icerik: (turler) => KartListesi(
            altBosluk: KartListesi.dugmePayi,
            yenile: () {
              yenile();
              return Future.wait([
                ref.read(kategorilerProvider.future),
                ref.read(urunTurleriProvider.future),
              ]);
            },
            // Kart açılınca yanındaki de uzardı, bu yüzden yan yana dizilmez.
            ust: [
              for (final kategori in kategoriler)
                _KategoriKarti(kategori, [
                  for (final tur in turler)
                    if (tur.kategoriId == kategori.id) tur,
                ]),
            ],
            gruplar: const [],
          ),
        ),
      ),
    );
  }
}

class _KategoriKarti extends StatelessWidget {
  const _KategoriKarti(this.kategori, this.turler);

  final Kategori kategori;
  final List<UrunTuru> turler;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        // Liste yenilenince ve kaydırılınca açık kart açık kalır.
        key: PageStorageKey(kategori.id),
        shape: const Border(),
        leading: _Gorsel(kategori.gorsel, kategori.renk),
        title: Text(kategori.ad, style: tema.textTheme.titleMedium),
        subtitle: _AltBilgi(
          turler.isEmpty ? 'Ürün türü yok' : '${turler.length} ürün türü',
          aktif: kategori.aktif,
        ),
        children: [
          for (final tur in turler)
            ListTile(
              leading: _Gorsel(tur.gorsel, kategori.renk),
              title: Text(tur.ad),
              subtitle: _AltBilgi('Birimi: ${tur.birim}', aktif: tur.aktif),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => formuAlttanAc(
                context,
                _UrunTuruFormu(kategori: kategori, tur: tur),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                TextButton(
                  onPressed: () =>
                      formuAlttanAc(context, _KategoriFormu(kategori)),
                  child: const Text('Kategoriyi düzenle'),
                ),
                TextButton(
                  onPressed: () => formuAlttanAc(
                    context,
                    _UrunTuruFormu(kategori: kategori),
                  ),
                  child: const Text('Ürün türü ekle'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Gorsel extends StatelessWidget {
  const _Gorsel(this.gorsel, this.renk);

  final String? gorsel;
  final String renk;

  @override
  Widget build(BuildContext context) =>
      UrunGorseli(gorsel: gorsel, renk: renk, genislik: 44, yukseklik: 44);
}

class _AltBilgi extends StatelessWidget {
  const _AltBilgi(this.metin, {required this.aktif});

  final String metin;
  final bool aktif;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [Text(metin), if (!aktif) const BilgiEtiketi('Pasif')],
  );
}

/// Aktif kaydı pasif yapmadan önce sorar, geri açarken sormaz.
IkinciIslem _aktiflikIslemi({
  required String ad,
  required bool aktif,
  required Future<void> Function({required bool aktif}) degistir,
}) => (
  metin: aktif ? 'Pasif yap' : 'Aktif yap',
  onay: aktif
      ? OnayPenceresi(
          baslik: 'Pasif yapılsın mı?',
          mesaj:
              '“$ad” yeni ihale ve ürün formunda çıkmaz. '
              'Eski kayıtlarda görünmeye devam eder.',
          onayMetni: 'Pasif yap',
        )
      : null,
  calistir: () => degistir(aktif: !aktif),
);

class _KategoriFormu extends ConsumerStatefulWidget {
  const _KategoriFormu([this.kategori]);

  /// Verilmezse yeni kategori eklenir.
  final Kategori? kategori;

  @override
  ConsumerState<_KategoriFormu> createState() => _KategoriFormuState();
}

class _KategoriFormuState extends ConsumerState<_KategoriFormu> {
  late final _ad = TextEditingController(text: widget.kategori?.ad);
  late String? _renk = widget.kategori?.renk;

  @override
  void dispose() {
    _ad.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    await ref
        .read(kategorilerProvider.notifier)
        .kaydet(id: widget.kategori?.id, ad: _ad.text.trim(), renk: _renk!);
    if (mounted) formuKapat(context, 'Kategori kaydedildi.');
  }

  Future<void> _aktiflikDegistir({required bool aktif}) async {
    await ref
        .read(kategorilerProvider.notifier)
        .aktiflikDegistir(widget.kategori!.id, aktif: aktif);
    if (mounted) {
      formuKapat(
        context,
        aktif ? 'Kategori aktif yapıldı.' : 'Kategori pasif yapıldı.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kategori = widget.kategori;
    return FormSayfasi(
      alttan: true,
      baslik: kategori == null ? 'Kategori ekle' : 'Kategoriyi düzenle',
      gonderMetni: 'Kategoriyi kaydet',
      gonder: _kaydet,
      ikinciIslem: kategori == null
          ? null
          : _aktiflikIslemi(
              ad: kategori.ad,
              aktif: kategori.aktif,
              degistir: _aktiflikDegistir,
            ),
      alanlar: [
        TextFormField(
          controller: _ad,
          textCapitalization: TextCapitalization.words,
          validator: Dogrulama.kategoriAdi,
          decoration: const InputDecoration(
            labelText: 'Kategori adı',
            helperText: '2-40 karakter.',
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: _renk,
          isExpanded: true,
          onChanged: (renk) => _renk = renk,
          validator: (renk) => renk == null ? 'Listeden bir renk seçin.' : null,
          decoration: const InputDecoration(labelText: 'Renk'),
          items: [
            for (final MapEntry(key: kod, value: ad) in {
              ...Renkler.kategoriler,
              // Renk listeden çıkarılmış olabilir.
              if (kategori != null &&
                  !Renkler.kategoriler.containsKey(kategori.renk))
                kategori.renk: 'Şimdiki renk',
            }.entries)
              DropdownMenuItem(
                value: kod,
                child: Row(
                  spacing: 12,
                  children: [
                    Icon(Icons.circle, color: Renkler.koddan(kod)),
                    Flexible(child: Text(ad)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _UrunTuruFormu extends ConsumerStatefulWidget {
  const _UrunTuruFormu({required this.kategori, this.tur});

  final Kategori kategori;

  /// Verilmezse yeni ürün türü eklenir.
  final UrunTuru? tur;

  @override
  ConsumerState<_UrunTuruFormu> createState() => _UrunTuruFormuState();
}

class _UrunTuruFormuState extends ConsumerState<_UrunTuruFormu> {
  late final _ad = TextEditingController(text: widget.tur?.ad);
  late String? _birim = widget.tur?.birim;

  @override
  void dispose() {
    _ad.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    await ref
        .read(urunTurleriProvider.notifier)
        .kaydet(
          id: widget.tur?.id,
          kategoriId: widget.kategori.id,
          ad: _ad.text.trim(),
          birim: _birim!,
        );
    if (mounted) formuKapat(context, 'Ürün türü kaydedildi.');
  }

  Future<void> _aktiflikDegistir({required bool aktif}) async {
    await ref
        .read(urunTurleriProvider.notifier)
        .aktiflikDegistir(widget.tur!.id, aktif: aktif);
    if (mounted) {
      formuKapat(
        context,
        aktif ? 'Ürün türü aktif yapıldı.' : 'Ürün türü pasif yapıldı.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tur = widget.tur;
    return FormSayfasi(
      alttan: true,
      baslik: tur == null ? 'Ürün türü ekle' : 'Ürün türünü düzenle',
      gonderMetni: 'Ürün türünü kaydet',
      gonder: _kaydet,
      ikinciIslem: tur == null
          ? null
          : _aktiflikIslemi(
              ad: tur.ad,
              aktif: tur.aktif,
              degistir: _aktiflikDegistir,
            ),
      alanlar: [
        Text('Kategori: ${widget.kategori.ad}'),
        TextFormField(
          controller: _ad,
          textCapitalization: TextCapitalization.sentences,
          validator: Dogrulama.urunTuruAdi,
          decoration: const InputDecoration(
            labelText: 'Ürün türü adı',
            helperText: '2-60 karakter.',
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: _birim,
          isExpanded: true,
          onChanged: (birim) => _birim = birim,
          validator: (birim) =>
              birim == null ? 'Listeden bir birim seçin.' : null,
          decoration: InputDecoration(
            labelText: 'Birim',
            helperText: tur == null
                ? null
                : 'Değişirse eski ihalelerin miktarı da yeni birimle yazılır.',
          ),
          items: [
            for (final birim in UrunTuru.birimler)
              DropdownMenuItem(value: birim, child: Text(birim)),
          ],
        ),
      ],
    );
  }
}
