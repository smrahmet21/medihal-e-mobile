import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dogrulama.dart';
import '../../providers/oturum_provider.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/sifre_alani.dart';

/// E14
class SifreDegistirScreen extends ConsumerStatefulWidget {
  const SifreDegistirScreen({super.key});

  @override
  ConsumerState<SifreDegistirScreen> createState() =>
      _SifreDegistirScreenState();
}

class _SifreDegistirScreenState extends ConsumerState<SifreDegistirScreen> {
  final _simdiki = TextEditingController();
  final _yeni = TextEditingController();
  final _tekrar = TextEditingController();

  @override
  void dispose() {
    for (final kontrolcu in [_simdiki, _yeni, _tekrar]) {
      kontrolcu.dispose();
    }
    super.dispose();
  }

  Future<void> _gonder() async {
    await ref
        .read(oturumProvider.notifier)
        .sifreDegistir(simdiki: _simdiki.text, yeni: _yeni.text);
    if (mounted) formuKapat(context, 'Şifreniz değişti.');
  }

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: FormSayfasi(
        baslik: 'Şifre değiştir',
        gonderMetni: 'Şifreyi değiştir',
        gonder: _gonder,
        alanlar: [
          SifreAlani(
            etiket: 'Şu anki şifre',
            kontrolcu: _simdiki,
            ipucu: AutofillHints.password,
            dogrula: (deger) =>
                (deger ?? '').isEmpty ? 'Şu anki şifrenizi yazın.' : null,
          ),
          SifreAlani(
            etiket: 'Yeni şifre',
            kontrolcu: _yeni,
            ipucu: AutofillHints.newPassword,
            yardim: 'En az 8 karakter.',
            dogrula: (deger) =>
                Dogrulama.sifre(deger) ??
                (deger == _simdiki.text
                    ? 'Yeni şifre eskisinden farklı olmalı.'
                    : null),
          ),
          SifreAlani(
            etiket: 'Yeni şifre tekrar',
            kontrolcu: _tekrar,
            ipucu: AutofillHints.newPassword,
            dogrula: (deger) =>
                deger == _yeni.text ? null : 'İki şifre aynı değil.',
          ),
        ],
      ),
    );
  }
}
