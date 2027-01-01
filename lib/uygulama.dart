import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router.dart';
import 'core/tema.dart';
import 'providers/bildirim_provider.dart';
import 'providers/oturum_provider.dart';
import 'widgets/uc_durum.dart';

class Uygulama extends ConsumerStatefulWidget {
  const Uygulama({super.key});

  @override
  ConsumerState<Uygulama> createState() => _UygulamaState();
}

class _UygulamaState extends ConsumerState<Uygulama> {
  final _mesajlar = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    // Bildirim hangi ekranda olunursa olunsun kısaca görünür, listesi açıksa orada zaten belirir.
    ref.listen(sonBildirimProvider, (_, bildirim) {
      final yol = ref.read(routerProvider).state.uri.path;
      if (bildirim == null || yol == '/bildirimler') return;
      _mesajlar.currentState?.showSnackBar(
        SnackBar(content: Text(bildirim.metin)),
      );
    });
    return MaterialApp.router(
      scaffoldMessengerKey: _mesajlar,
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
