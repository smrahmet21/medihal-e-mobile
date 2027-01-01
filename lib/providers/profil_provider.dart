import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/hatalar.dart';
import '../models/bildirim_tercihi.dart';
import '../models/profil.dart';
import '../repositories/profil_repository.dart';
import 'oturum_provider.dart';

/// Giriş yapmış kullanıcının profili ve kuruluşu. E11 ve E12 kullanır.
final profilimProvider =
    AsyncNotifierProvider<ProfilimNotifier, ProfilAyrintisi>(
      ProfilimNotifier.new,
    );

/// Yalnızca kurum ve firmada bulunan alanlar.
typedef KurulusDegisikligi = ({int sehirId, String adres, String tanitim});

class ProfilimNotifier extends AsyncNotifier<ProfilAyrintisi> {
  @override
  Future<ProfilAyrintisi> build() {
    final kimlik = ref.watch(kullaniciKimligiProvider);
    if (kimlik == null) throw const YetkiHatasi();
    return ref.watch(profilRepositoryProvider).ayrintilar(kimlik);
  }

  /// İki tablo ayrı ayrı güncellenir. İkincisi kaydedilemezse hatada hangisi olduğu yazar.
  Future<void> kaydet({
    required String adSoyad,
    required String? telefon,
    KurulusDegisikligi? kurulus,
  }) async {
    final profiller = ref.read(profilRepositoryProvider);
    final (:profil, :kurum, :firma) = state.requireValue;
    await profiller.profilKaydet(profil.id, adSoyad: adSoyad, telefon: telefon);
    try {
      if (kurulus == null) return;
      if (kurum != null) {
        await profiller.kurumKaydet(
          kurum.id,
          sehirId: kurulus.sehirId,
          adres: kurulus.adres,
          tanitim: kurulus.tanitim,
        );
      } else if (firma != null) {
        await profiller.firmaKaydet(
          firma.id,
          sehirId: kurulus.sehirId,
          tanitim: kurulus.tanitim,
        );
      }
    } on UygulamaHatasi catch (hata) {
      final kurulusTuru = kurum == null ? 'firma' : 'kurum';
      throw KuralHatasi(
        'Ad soyad ve telefon kaydedildi, $kurulusTuru bilgileri kaydedilemedi. '
        '${hata.mesaj}',
      );
    } finally {
      ref.invalidateSelf();
    }
  }
}

final bildirimTercihiProvider =
    AsyncNotifierProvider<BildirimTercihiNotifier, BildirimTercihi>(
      BildirimTercihiNotifier.new,
    );

class BildirimTercihiNotifier extends AsyncNotifier<BildirimTercihi> {
  @override
  Future<BildirimTercihi> build() {
    final kimlik = ref.watch(kullaniciKimligiProvider);
    if (kimlik == null) throw const YetkiHatasi();
    return ref.watch(profilRepositoryProvider).tercih(kimlik);
  }

  /// Ekranda hemen değişir, kaydedilemezse yalnızca bu tür eski haline döner.
  Future<void> degistir(TercihTuru tur, {required bool acik}) async {
    final kimlik = ref.read(kullaniciKimligiProvider)!;
    void yaz({required bool acik}) =>
        state = state.whenData((tercih) => tercih.degistir(tur, acik: acik));

    yaz(acik: acik);
    try {
      await ref
          .read(profilRepositoryProvider)
          .tercihKaydet(kimlik, tur, acik: acik);
    } on UygulamaHatasi {
      yaz(acik: !acik);
      rethrow;
    }
  }
}
