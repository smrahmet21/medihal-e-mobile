import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dogrulama.dart';
import '../../providers/oturum_provider.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/sifre_alani.dart';

/// E01
class GirisScreen extends ConsumerStatefulWidget {
  const GirisScreen({super.key});

  @override
  ConsumerState<GirisScreen> createState() => _GirisScreenState();
}

class _GirisScreenState extends ConsumerState<GirisScreen> {
  final _eposta = TextEditingController();
  final _sifre = TextEditingController();

  @override
  void dispose() {
    _eposta.dispose();
    _sifre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return AutofillGroup(
      child: FormSayfasi(
        kapatirkenSor: false,
        gonderMetni: 'Giriş yap',
        // Girişten sonraki ekranı yönlendirici seçer.
        gonder: () => ref
            .read(oturumProvider.notifier)
            .girisYap(eposta: _eposta.text.trim(), sifre: _sifre.text),
        ust: Padding(
          padding: const EdgeInsets.only(top: 48, bottom: 16),
          child: Column(
            spacing: 8,
            children: [
              Icon(
                Icons.medical_services_outlined,
                size: 56,
                color: tema.colorScheme.primary,
              ),
              Text(
                'MEDİHAL-E',
                textAlign: TextAlign.center,
                style: tema.textTheme.headlineMedium?.copyWith(
                  color: tema.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Hastaneler için kapalı teklifli medikal ihale',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        alanlar: [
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
            ipucu: AutofillHints.password,
            dogrula: (deger) =>
                (deger ?? '').isEmpty ? 'Şifrenizi yazın.' : null,
          ),
        ],
        alt: TextButton(
          key: const ValueKey('kayitOl'),
          onPressed: () => context.push('/kayit'),
          child: const Text('Hesabınız yok mu? Kayıt olun'),
        ),
      ),
    );
  }
}
