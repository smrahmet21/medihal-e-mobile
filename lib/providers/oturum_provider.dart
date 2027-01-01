import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/hesap_durumu.dart';
import '../models/oturum.dart';
import '../models/rol.dart';
import '../repositories/profil_repository.dart';
import '../services/auth_service.dart';

/// Giriş yapmış kullanıcının kimliği, yoksa `null`.
///
/// Kullanıcıya ait veri tutan her sağlayıcı bunu izler (`ref.watch`). Böylece çıkışta ve hesap
/// değişiminde hepsi kendiliğinden sıfırlanır, tek tek saymak gerekmez.
final kullaniciKimligiProvider = NotifierProvider<KullaniciKimligi, String?>(
  KullaniciKimligi.new,
);

class KullaniciKimligi extends Notifier<String?> {
  @override
  String? build() {
    final servis = ref.watch(authServiceProvider);
    final abonelik = servis.oturumDegisimi.listen((_) => esitle());
    ref.onDispose(abonelik.cancel);
    return servis.kullaniciId;
  }

  void esitle() => state = ref.read(authServiceProvider).kullaniciId;
}

final oturumProvider = AsyncNotifierProvider<OturumNotifier, Oturum>(
  OturumNotifier.new,
);

/// Profil okunamazsa oturum kapatılmaz, sağlayıcı hata durumuna geçer ve [yenile] yeniden dener.
class OturumNotifier extends AsyncNotifier<Oturum> {
  @override
  Future<Oturum> build() async {
    final kimlik = ref.watch(kullaniciKimligiProvider);
    if (kimlik == null) return const OturumYok();

    // Yönetici hesabı askıya almış veya yetkiyi değiştirmiş olabilir.
    final dinleyici = AppLifecycleListener(onResume: ref.invalidateSelf);
    ref.onDispose(dinleyici.dispose);

    final (:profil, :yetkiler, :kurulusId) = await ref
        .watch(profilRepositoryProvider)
        .kendim(kimlik);
    return profil.durum == HesapDurumu.onayli
        ? OturumAcik(profil.rol, yetkiler, kurulusId: kurulusId)
        : OturumBekliyor(profil.durum, profil.durumNotu);
  }

  Future<void> girisYap({required String eposta, required String sifre}) async {
    await ref.read(authServiceProvider).girisYap(eposta: eposta, sifre: sifre);
    await yenile();
  }

  Future<void> kayitOl({
    required Rol rol,
    required String adSoyad,
    required String eposta,
    required String sifre,
    KurulusBilgisi? kurulus,
  }) async {
    await ref
        .read(authServiceProvider)
        .kayitOl(
          rol: rol,
          adSoyad: adSoyad,
          eposta: eposta,
          sifre: sifre,
          kurulus: kurulus,
        );
    await yenile();
  }

  Future<void> sifreDegistir({required String simdiki, required String yeni}) =>
      ref.read(authServiceProvider).sifreDegistir(simdiki: simdiki, yeni: yeni);

  Future<void> cikisYap() async {
    await ref.read(authServiceProvider).cikisYap();
    await yenile();
  }

  /// Profili ve yetkileri yeniden okur, bitince döner.
  Future<void> yenile() async {
    ref.read(kullaniciKimligiProvider.notifier).esitle();
    ref.invalidateSelf();
    await future;
  }
}

/// Onaylı hesabın rolü, yoksa `null`.
final rolumProvider = Provider<Rol?>(
  (ref) => switch (ref.watch(oturumProvider).value) {
    OturumAcik(:final rol) => rol,
    _ => null,
  },
);

/// Düğmeler ve kısayollar buna göre gösterilir. Asıl kontrol veritabanındadır (K2).
final yetkilerProvider = Provider<Set<String>>(
  (ref) => switch (ref.watch(oturumProvider).value) {
    OturumAcik(:final yetkiler) => yetkiler,
    _ => const {},
  },
);

/// Giriş yapmış firmanın veya kurumun kimliği. Kullanıcı değişince değişir, izleyen sağlayıcılar sıfırlanır.
final kurulusIdProvider = Provider<String?>(
  (ref) => switch (ref.watch(oturumProvider).value) {
    OturumAcik(:final kurulusId) => kurulusId,
    _ => null,
  },
);
