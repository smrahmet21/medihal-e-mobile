import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dogrulama.dart';
import '../../providers/profil_provider.dart';
import '../../models/profil.dart';
import '../../widgets/bilgi_satiri.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/sehir_alani.dart';
import '../../widgets/uc_durum.dart';

/// E12
class ProfilDuzenleScreen extends ConsumerWidget {
  const ProfilDuzenleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profili düzenle')),
      body: UcDurum(
        durum: ref.watch(profilimProvider),
        yenile: () => ref.invalidate(profilimProvider),
        icerik: _ProfilFormu.new,
      ),
    );
  }
}

class _ProfilFormu extends ConsumerStatefulWidget {
  const _ProfilFormu(this.ayrinti);

  final ProfilAyrintisi ayrinti;

  @override
  ConsumerState<_ProfilFormu> createState() => _ProfilFormuState();
}

class _ProfilFormuState extends ConsumerState<_ProfilFormu> {
  late final _adSoyad = TextEditingController(
    text: widget.ayrinti.profil.adSoyad,
  );
  late final _telefon = TextEditingController(
    text: widget.ayrinti.profil.telefon,
  );
  late final _adres = TextEditingController(text: widget.ayrinti.kurum?.adres);
  late final _tanitim = TextEditingController(
    text: widget.ayrinti.kurum?.tanitim ?? widget.ayrinti.firma?.tanitim,
  );
  late int? _sehirId =
      widget.ayrinti.kurum?.sehirId ?? widget.ayrinti.firma?.sehirId;

  @override
  void dispose() {
    for (final kontrolcu in [_adSoyad, _telefon, _adres, _tanitim]) {
      kontrolcu.dispose();
    }
    super.dispose();
  }

  Future<void> _kaydet() async {
    final telefon = _telefon.text.trim();
    final sehirId = _sehirId;
    await ref
        .read(profilimProvider.notifier)
        .kaydet(
          adSoyad: _adSoyad.text.trim(),
          telefon: telefon.isEmpty ? null : telefon,
          kurulus: sehirId == null
              ? null
              : (
                  sehirId: sehirId,
                  adres: _adres.text.trim(),
                  tanitim: _tanitim.text.trim(),
                ),
        );
    if (mounted) formuKapat(context, 'Profiliniz kaydedildi.');
  }

  @override
  Widget build(BuildContext context) {
    final (profil: _, :kurum, :firma) = widget.ayrinti;
    return FormSayfasi(
      gonderMetni: 'Profili kaydet',
      gonder: _kaydet,
      ust: _KilitliBilgiler(widget.ayrinti),
      alanlar: [
        TextFormField(
          controller: _adSoyad,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          validator: Dogrulama.adSoyad,
          decoration: const InputDecoration(
            labelText: 'Ad soyad',
            helperText: '2-120 karakter.',
          ),
        ),
        TextFormField(
          controller: _telefon,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.telephoneNumber],
          validator: Dogrulama.telefon,
          decoration: const InputDecoration(
            labelText: 'Telefon',
            helperText: 'Boş bırakılabilir. Örneğin 0312 000 00 00.',
          ),
        ),
        if (kurum != null || firma != null)
          SehirAlani(secili: _sehirId, secildi: (id) => _sehirId = id),
        if (kurum != null)
          TextFormField(
            controller: _adres,
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 4,
            validator: Dogrulama.adres,
            decoration: const InputDecoration(
              labelText: 'Adres',
              helperText: 'Boş bırakılabilir, en çok 300 karakter.',
            ),
          ),
        if (kurum != null || firma != null)
          TextFormField(
            controller: _tanitim,
            textCapitalization: TextCapitalization.sentences,
            minLines: 3,
            maxLines: 8,
            validator: Dogrulama.tanitim,
            decoration: const InputDecoration(
              labelText: 'Tanıtım',
              helperText: 'Boş bırakılabilir, en çok 1000 karakter.',
            ),
          ),
      ],
    );
  }
}

/// Yönetici hesabı bu bilgilere bakarak onaylar, sonradan değişmezler (G21).
class _KilitliBilgiler extends StatelessWidget {
  const _KilitliBilgiler(this.ayrinti);

  final ProfilAyrintisi ayrinti;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final (:profil, :kurum, :firma) = ayrinti;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (kurum != null)
              BilgiSatiri(etiket: 'Kurum adı', deger: kurum.ad),
            if (firma != null)
              BilgiSatiri(etiket: 'Firma adı', deger: firma.ad),
            if (profil.vergiNo case final vergiNo?)
              BilgiSatiri(etiket: 'Vergi numarası', deger: vergiNo),
            BilgiSatiri(etiket: 'E-posta', deger: profil.eposta),
            BilgiSatiri(etiket: 'Rol', deger: profil.rol.ad),
            const Divider(height: 24),
            Row(
              spacing: 8,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 20,
                  color: tema.colorScheme.onSurfaceVariant,
                ),
                const Expanded(
                  child: Text('Bu bilgiler onaylandığı için değiştirilemez.'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
