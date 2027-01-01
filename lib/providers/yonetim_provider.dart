import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/hatalar.dart';
import '../models/hesap_durumu.dart';
import '../models/kullanici.dart';
import '../models/rol.dart';
import '../models/yetki.dart';
import '../repositories/kullanici_repository.dart';
import '../repositories/rol_repository.dart';
import 'ana_sayfa_provider.dart';
import 'firma_provider.dart';
import 'oturum_provider.dart';
import 'sayfali_liste.dart';

/// E25, her sekme ayrı listedir.
final kullanicilarProvider = AsyncNotifierProvider.autoDispose
    .family<KullanicilarNotifier, SayfaliListe<Kullanici>, HesapDurumu>(
      KullanicilarNotifier.new,
    );

class KullanicilarNotifier extends SayfaliNotifier<Kullanici> {
  KullanicilarNotifier(this.durum);

  final HesapDurumu durum;

  @override
  int get sayfaBoyu => KullaniciRepository.sayfaBoyu;

  @override
  Future<List<Kullanici>> sayfa(int atla) =>
      ref.read(kullaniciRepositoryProvider).kullanicilar(durum, atla: atla);
}

/// Onay bekleyen hesap sayısı.
final bekleyenHesapProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(kullaniciKimligiProvider);
  return ref.watch(kullaniciRepositoryProvider).sayisi(HesapDurumu.beklemede);
});

/// E26
final kullaniciProvider = AsyncNotifierProvider.autoDispose
    .family<KullaniciNotifier, Kullanici, String>(KullaniciNotifier.new);

class KullaniciNotifier extends AsyncNotifier<Kullanici> {
  KullaniciNotifier(this.id);

  final String id;

  @override
  Future<Kullanici> build() {
    ref.watch(kullaniciKimligiProvider);
    return ref.watch(kullaniciRepositoryProvider).kullanici(id);
  }

  Future<void> durumDegistir(HesapDurumu durum, {String? neden}) => _degistir(
    () => ref
        .read(kullaniciRepositoryProvider)
        .durumDegistir(id, durum, neden: neden),
  );

  Future<void> rolDegistir(Rol rol) =>
      _degistir(() => ref.read(rolRepositoryProvider).rolDegistir(id, rol));

  /// Hatada da yenilenir: başka bir yönetici hesabı az önce değiştirmiş olabilir.
  Future<void> _degistir(Future<void> Function() istek) async {
    // İşlem sürerken sayfadan çıkılırsa da listeler yenilenir.
    final acikTut = ref.keepAlive();
    try {
      await istek();
    } finally {
      acikTut.close();
      if (ref.mounted) {
        ref
          ..invalidateSelf()
          ..invalidate(kullanicilarProvider)
          ..invalidate(bekleyenHesapProvider)
          // Firmalar listesinde yalnızca onaylı firmalar bulunur (G20).
          ..invalidate(firmalarProvider)
          ..anaSayfayiYenile();
      }
    }
  }
}

typedef RolYonetimi = ({List<YetkiTanimi> yetkiler, RolYetkileri rolYetkileri});

/// E27
final rollerProvider =
    AsyncNotifierProvider.autoDispose<RollerNotifier, RolYonetimi>(
      RollerNotifier.new,
    );

class RollerNotifier extends AsyncNotifier<RolYonetimi> {
  @override
  Future<RolYonetimi> build() async {
    ref.watch(kullaniciKimligiProvider);
    final roller = ref.watch(rolRepositoryProvider);
    return (
      yetkiler: await roller.yetkiler(),
      rolYetkileri: await roller.rolYetkileri(),
    );
  }

  /// Ekranda hemen değişir, kaydedilemezse eski haline döner.
  Future<void> yetkiDegistir(
    Rol rol,
    String yetki, {
    required bool acik,
  }) async {
    final kendiRolum = ref.read(rolumProvider) == rol;
    _yaz(rol, yetki, acik: acik);
    try {
      await ref
          .read(rolRepositoryProvider)
          .yetkiDegistir(rol, yetki, acik: acik);
    } on UygulamaHatasi {
      if (ref.mounted) _yaz(rol, yetki, acik: !acik);
      rethrow;
    }
    // Yöneticinin kendi sekmeleri ve düğmeleri de hemen uyar.
    if (kendiRolum && ref.mounted) ref.invalidate(oturumProvider);
  }

  void _yaz(Rol rol, String yetki, {required bool acik}) =>
      state = state.whenData(
        (veri) => (
          yetkiler: veri.yetkiler,
          rolYetkileri: {
            ...veri.rolYetkileri,
            rol: {
              for (final kod in veri.rolYetkileri[rol]!)
                if (kod != yetki) kod,
              if (acik) yetki,
            },
          },
        ),
      );
}
