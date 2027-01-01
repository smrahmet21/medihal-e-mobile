import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router.dart';
import 'core/tema.dart';
import 'providers/oturum_provider.dart';
import 'widgets/uc_durum.dart';

class Uygulama extends ConsumerWidget {
  const Uygulama({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'MEDİHAL-E',
      debugShowCheckedModeBanner: false,
      theme: uygulamaTemasi(),
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      builder: (_, sayfa) => _Acilis(sayfa: sayfa!),
    );
  }
}

/// Kimin girdiği öğrenilene kadar hiçbir ekran açılmaz. İnternet yoksa kullanıcı çıkış yapmış
/// sayılmaz, yeniden deneyebilir.
class _Acilis extends ConsumerWidget {
  const _Acilis({required this.sayfa});

  final Widget sayfa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final oturum = ref.watch(oturumProvider);
    if (oturum.hasValue) return sayfa;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: UcDurum(
                durum: oturum,
                yenile: () => ref.invalidate(oturumProvider),
                icerik: (_) => sayfa,
              ),
            ),
            if (oturum.hasError)
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextButton(
                  onPressed: ref.read(oturumProvider.notifier).cikisYap,
                  child: const Text('Çıkış yap'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
