import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/yetkiler.dart';
import '../models/ana_sayfa_ozeti.dart';
import '../models/ihale.dart';
import '../models/ihale_durumu.dart';
import '../models/rol.dart';
import '../repositories/ihale_repository.dart';
import '../repositories/rapor_repository.dart';
import 'ihale_provider.dart';
import 'oturum_provider.dart';
import 'urun_provider.dart';

/// E04'teki sayılar. Listeden ayrı yüklenir, biri hata verince diğeri görünür.
final anaSayfaOzetiProvider = FutureProvider.autoDispose<AnaSayfaOzeti>((ref) {
  ref
    ..watch(kullaniciKimligiProvider)
    ..watch(rolumProvider);
  return ref.watch(raporRepositoryProvider).anaSayfa();
});

typedef AnaSayfaListesi = ({
  List<SonucluIhale> ihaleler,

  /// Ürünü olmayan firmanın alanı belli değildir, liste yerine yönlendirme görür (G10).
  bool urunGerekli,
});

/// E04'teki en çok 5 ihale.
final anaSayfaListesiProvider = FutureProvider.autoDispose<AnaSayfaListesi>((
  ref,
) async {
  ref.watch(kullaniciKimligiProvider);
  final ihaleler = ref.watch(ihaleRepositoryProvider);
  AnaSayfaListesi liste(List<Ihale> kayitlar) => (
    ihaleler: [
      for (final ihale in kayitlar) (ihale: ihale, sonucSecildi: false),
    ],
    urunGerekli: false,
  );

  switch (ref.watch(rolumProvider)) {
    case Rol.kurum:
      final sonucGorebilir = ref
          .watch(yetkilerProvider)
          .contains(Yetki.teklifIncele);
      final kayitlar = await ref.watch(ihalelerimProvider.future);
      return (
        ihaleler: [
          if (sonucGorebilir) ...kayitlar.where((kayit) => kayit.sonucBekliyor),
          ...kayitlar.where((kayit) => kayit.ihale.durum == IhaleDurumu.acik),
        ].take(IhaleRepository.kisaListeBoyu).toList(),
        urunGerekli: false,
      );
    case Rol.firma:
      final urunler = await ref.watch(urunlerimProvider.future);
      if (urunler.isEmpty) {
        return (ihaleler: const <SonucluIhale>[], urunGerekli: true);
      }
      return liste(
        await ihaleler.alandakiAciklar({
          for (final urun in urunler) urun.kategori.id,
        }),
      );
    case Rol.yonetici:
      return liste(await ihaleler.sonAcilanlar());
    case Rol.denetci:
      return liste(await ihaleler.sonKapananlar());
    case null:
      return liste(const []);
  }
});

extension AnaSayfaYenileme on Ref {
  /// Ana sayfadaki sayıları değiştiren her işlemden sonra çağrılır.
  ///
  /// Liste `ihalelerimProvider` ve `urunlerimProvider` verisini kullanır. Onların içinden
  /// `ref.invalidate` çağrısını Riverpod döngü sayar, kapsayıcının çağrısında bu denetim yoktur.
  void anaSayfayiYenile() => container
    ..invalidate(anaSayfaOzetiProvider)
    ..invalidate(anaSayfaListesiProvider);
}
