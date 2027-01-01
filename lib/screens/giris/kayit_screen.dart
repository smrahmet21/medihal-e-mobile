import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dogrulama.dart';
import '../../models/rol.dart';
import '../../models/sehir.dart';
import '../../providers/katalog_provider.dart';
import '../../providers/oturum_provider.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/sifre_alani.dart';
import '../../widgets/uc_durum.dart';

/// Yönetici hesabı kayıt ekranından açılamaz (G21).
const _hesapTurleri = {
  Rol.kurum: 'İhale açar, gelen teklifleri karşılaştırır ve kazananı seçer.',
  Rol.firma: 'Ürünlerini ekler, ihalelere kapalı teklif verir.',
  Rol.denetci: 'Kapanmış ihaleleri inceler, hiçbir şeyi değiştiremez.',
};

/// E02
class KayitScreen extends ConsumerStatefulWidget {
  const KayitScreen({super.key});

  @override
  ConsumerState<KayitScreen> createState() => _KayitScreenState();
}

class _KayitScreenState extends ConsumerState<KayitScreen> {
  final _adSoyad = TextEditingController();
  final _kurulusAdi = TextEditingController();
  final _vergiNo = TextEditingController();
  final _eposta = TextEditingController();
  final _sifre = TextEditingController();
  final _sifreTekrar = TextEditingController();
  Rol? _tur;
  int? _sehirId;

  bool get _kurulusVar => _tur == Rol.kurum || _tur == Rol.firma;

  @override
  void dispose() {
    for (final kontrolcu in [
      _adSoyad,
      _kurulusAdi,
      _vergiNo,
      _eposta,
      _sifre,
      _sifreTekrar,
    ]) {
      kontrolcu.dispose();
    }
    super.dispose();
  }

  Future<void> _gonder() => ref
      .read(oturumProvider.notifier)
      .kayitOl(
        rol: _tur!,
        adSoyad: _adSoyad.text.trim(),
        eposta: _eposta.text.trim(),
        sifre: _sifre.text,
        kurulus: _kurulusVar
            ? (
                ad: _kurulusAdi.text.trim(),
                vergiNo: _vergiNo.text.trim(),
                sehirId: _sehirId!,
              )
            : null,
      );

  @override
  Widget build(BuildContext context) {
    final kurum = _tur == Rol.kurum;
    return AutofillGroup(
      child: FormSayfasi(
        baslik: 'Kayıt ol',
        gonderMetni: 'Kayıt ol',
        gonder: _gonder,
        // Hesap türü değişince araya alan girer. Anahtar olmasa bir alanın hatası ötekine geçerdi.
        alanlar: [
          _HesapTuruAlani(secildi: (tur) => setState(() => _tur = tur)),
          TextFormField(
            key: const ValueKey('adSoyad'),
            controller: _adSoyad,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            validator: Dogrulama.adSoyad,
            decoration: const InputDecoration(labelText: 'Ad soyad'),
          ),
          if (_kurulusVar) ...[
            TextFormField(
              key: const ValueKey('kurulusAdi'),
              controller: _kurulusAdi,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.organizationName],
              validator: kurum ? Dogrulama.kurumAdi : Dogrulama.firmaAdi,
              decoration: InputDecoration(
                labelText: kurum ? 'Kurum adı' : 'Firma adı',
              ),
            ),
            TextFormField(
              key: const ValueKey('vergiNo'),
              controller: _vergiNo,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: Dogrulama.vergiNo,
              decoration: const InputDecoration(
                labelText: 'Vergi numarası',
                helperText:
                    '10 rakam. Yönetici hesabınızı bununla kontrol eder.',
              ),
            ),
            _SehirAlani(secili: _sehirId, secildi: (id) => _sehirId = id),
          ],
          TextFormField(
            key: const ValueKey('eposta'),
            controller: _eposta,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            validator: Dogrulama.eposta,
            decoration: const InputDecoration(labelText: 'E-posta'),
          ),
          SifreAlani(
            key: const ValueKey('sifre'),
            etiket: 'Şifre',
            kontrolcu: _sifre,
            ipucu: AutofillHints.newPassword,
            yardim: 'En az 8 karakter.',
            dogrula: Dogrulama.sifre,
          ),
          SifreAlani(
            key: const ValueKey('sifreTekrar'),
            etiket: 'Şifre tekrar',
            kontrolcu: _sifreTekrar,
            ipucu: AutofillHints.newPassword,
            dogrula: (deger) =>
                deger == _sifre.text ? null : 'İki şifre aynı değil.',
          ),
        ],
        alt: Text(
          'Hesabınız, yönetici onayladıktan sonra açılır.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

class _HesapTuruAlani extends StatelessWidget {
  const _HesapTuruAlani({required this.secildi});

  final ValueChanged<Rol> secildi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FormField<Rol>(
      validator: (tur) => tur == null ? 'Hesap türünü seçin.' : null,
      builder: (alan) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text('Hesap türü', style: tema.textTheme.titleMedium),
          Card(
            clipBehavior: Clip.antiAlias,
            child: RadioGroup<Rol>(
              groupValue: alan.value,
              onChanged: (tur) {
                alan.didChange(tur);
                secildi(tur!);
              },
              child: Column(
                children: [
                  for (final MapEntry(key: tur, value: aciklama)
                      in _hesapTurleri.entries)
                    RadioListTile(
                      value: tur,
                      title: Text(tur.ad),
                      subtitle: Text(aciklama),
                    ),
                ],
              ),
            ),
          ),
          if (alan.errorText case final hata?)
            Text(
              hata,
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.error,
              ),
            ),
        ],
      ),
    );
  }
}

class _SehirAlani extends ConsumerWidget {
  const _SehirAlani({required this.secili, required this.secildi});

  final int? secili;
  final ValueChanged<int?> secildi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return UcDurum<List<Sehir>>(
      durum: ref.watch(sehirlerProvider),
      yenile: () => ref.invalidate(sehirlerProvider),
      icerik: (sehirler) => DropdownButtonFormField<int>(
        initialValue: secili,
        isExpanded: true,
        menuMaxHeight: 400,
        onChanged: secildi,
        validator: (id) => id == null ? 'Listeden bir şehir seçin.' : null,
        decoration: const InputDecoration(labelText: 'Şehir'),
        items: [
          for (final sehir in sehirler)
            DropdownMenuItem(value: sehir.id, child: Text(sehir.ad)),
        ],
      ),
    );
  }
}
