import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/hatalar.dart';
import '../models/bildirim.dart';
import '../repositories/bildirim_repository.dart';
import 'ana_sayfa_provider.dart';
import 'ihale_provider.dart';
import 'oturum_provider.dart';
import 'sayfali_liste.dart';
import 'soru_provider.dart';
import 'teklif_provider.dart';

/// Zildeki sayı.
final okunmamisBildirimProvider = FutureProvider<int>((ref) async {
  if (ref.watch(kullaniciKimligiProvider) == null) return 0;
  return ref.watch(bildirimRepositoryProvider).okunmamisSayisi();
});

/// E10
final bildirimlerProvider =
    AsyncNotifierProvider.autoDispose<
      BildirimlerNotifier,
      SayfaliListe<Bildirim>
    >(BildirimlerNotifier.new);

class BildirimlerNotifier extends SayfaliNotifier<Bildirim> {
  @override
  int get sayfaBoyu => BildirimRepository.sayfaBoyu;

  @override
  Future<List<Bildirim>> sayfa(int atla) =>
      ref.read(bildirimRepositoryProvider).bildirimler(atla: atla);

  /// Kullanıcı ihaleyi açarken arkada çalışır. Kaydedilemezse bildirim okunmamış kalır, hata gösterilmez.
  Future<void> okunduYap(Bildirim bildirim) async {
    if (bildirim.okundu) return;
    void yaz(Bildirim yeni) => _kayitlariDegistir(
      (kayitlar) => [
        for (final kayit in kayitlar) kayit.id == yeni.id ? yeni : kayit,
      ],
    );

    yaz(bildirim.okunmus());
    await _sunucuda(() async {
      try {
        await ref.read(bildirimRepositoryProvider).okunduYap(bildirim.id);
      } on UygulamaHatasi {
        yaz(bildirim);
      }
    });
  }

  Future<void> hepsiniOkunduYap() => _sunucuda(() async {
    await ref.read(bildirimRepositoryProvider).hepsiniOkunduYap();
    _kayitlariDegistir(
      (kayitlar) => [for (final kayit in kayitlar) kayit.okunmus()],
    );
  });

  /// Satır ekranda durur, kapanma hareketi bitince [kaldir] çağrılır.
  Future<void> sil(String id) =>
      _sunucuda(() => ref.read(bildirimRepositoryProvider).sil(id));

  void kaldir(String id) => _kayitlariDegistir(
    (kayitlar) => [
      for (final kayit in kayitlar)
        if (kayit.id != id) kayit,
    ],
  );

  /// Kullanıcı sayfadan çıktıysa değiştirilecek liste kalmamıştır.
  void _kayitlariDegistir(
    List<Bildirim> Function(List<Bildirim> kayitlar) degistir,
  ) {
    if (!ref.mounted) return;
    state = state.whenData(
      (liste) => (
        kayitlar: degistir(liste.kayitlar),
        devamiVar: liste.devamiVar,
        devamHatasi: liste.devamHatasi,
      ),
    );
  }

  /// İşlem sürerken sayfadan çıkılırsa da zildeki sayı yenilenir.
  Future<void> _sunucuda(Future<void> Function() istek) async {
    final acikTut = ref.keepAlive();
    try {
      await istek();
    } finally {
      acikTut.close();
      if (ref.mounted) ref.invalidate(okunmamisBildirimProvider);
    }
  }
}

/// Uygulama açıkken gelen son bildirim. Oturum açılınca dinlemeye başlar, çıkışta ve hesap
/// değişince kanal kapanır.
final sonBildirimProvider = NotifierProvider<SonBildirimNotifier, Bildirim?>(
  SonBildirimNotifier.new,
);

class SonBildirimNotifier extends Notifier<Bildirim?> {
  @override
  Bildirim? build() {
    final kimlik = ref.watch(kullaniciKimligiProvider);
    if (kimlik == null) return null;

    final abonelik = ref
        .watch(bildirimRepositoryProvider)
        .yeniler(kimlik)
        .listen((bildirim) {
          _yenile();
          if (bildirim == null) return;
          if (bildirim.ihaleId case final id?) _ihaleyiYenile(id);
          state = bildirim;
        });
    // Uygulama arka plandayken akış durur, o arada gelenler listeden okunur.
    final dinleyici = AppLifecycleListener(onResume: _yenile);
    ref
      ..onDispose(abonelik.cancel)
      ..onDispose(dinleyici.dispose);
    return null;
  }

  void _yenile() => ref
    ..invalidate(okunmamisBildirimProvider)
    ..invalidate(bildirimlerProvider)
    ..anaSayfayiYenile();

  /// Bildirimin anlattığı ekran açık olabilir. "Sorunuz yanıtlandı" yazarken sorunun altında
  /// "Yanıt bekleniyor" kalmaz.
  void _ihaleyiYenile(String id) => ref
    ..invalidate(ihaleDetayiProvider(id))
    ..invalidate(sorularProvider(id))
    ..invalidate(tekliflerimProvider);
}
