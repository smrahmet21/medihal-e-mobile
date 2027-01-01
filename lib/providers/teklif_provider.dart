import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ihale_detayi.dart';
import '../models/ihale_durumu.dart';
import '../models/teklif.dart';
import '../models/teklif_araligi.dart';
import '../models/urun.dart';
import '../repositories/teklif_repository.dart';
import 'ana_sayfa_provider.dart';
import 'ihale_provider.dart';
import 'oturum_provider.dart';
import 'urun_provider.dart';

/// E22. Firmanın teklif işlemleri de buradan geçer.
final tekliflerimProvider =
    AsyncNotifierProvider<TekliflerimNotifier, List<Teklif>>(
      TekliflerimNotifier.new,
    );

class TekliflerimNotifier extends AsyncNotifier<List<Teklif>> {
  @override
  Future<List<Teklif>> build() async {
    final firmaId = ref.watch(kurulusIdProvider);
    if (firmaId == null) return const [];
    return ref.watch(teklifRepositoryProvider).firmaninTeklifleri(firmaId);
  }

  Future<void> ver(String ihaleId, TeklifTaslagi taslak) async {
    await ref.read(teklifRepositoryProvider).ver(ihaleId, taslak);
    _yenile(ihaleId);
    ref.invalidate(teklifDetayiProvider);
  }

  /// Açık detay sayfası yenilenmez, yoksa kapanırken "Teklif bulunamadı." yazardı.
  Future<void> geriCek(String ihaleId) async {
    await ref.read(teklifRepositoryProvider).geriCek(ihaleId);
    _yenile(ihaleId);
  }

  void _yenile(String ihaleId) => ref
    ..invalidateSelf()
    ..invalidate(ihaleDetayiProvider(ihaleId))
    ..invalidate(takipEttiklerimProvider)
    ..anaSayfayiYenile();
}

/// E23
final teklifDetayiProvider = FutureProvider.autoDispose
    .family<TeklifDetayi, String>((ref, id) {
      ref.watch(kullaniciKimligiProvider);
      return ref.watch(teklifRepositoryProvider).detay(id);
    });

typedef TeklifFormuVerisi = ({
  IhaleDetayi ihale,

  /// Firmanın ihalenin kategorisindeki ürünleri (G10).
  List<Urun> urunler,

  /// Daha önce verilen teklif.
  TeklifDetayi? teklif,
});

/// E21
final teklifFormuProvider = FutureProvider.autoDispose
    .family<TeklifFormuVerisi, String>((ref, ihaleId) async {
      final firmaId = ref.watch(kurulusIdProvider);
      final ihale = await ref.watch(ihaleDetayiProvider(ihaleId).future);
      final urunler = await ref.watch(urunlerimProvider.future);
      return (
        ihale: ihale,
        urunler: [
          for (final urun in urunler)
            if (urun.kategori.id == ihale.ihale.kategoriId) urun,
        ],
        teklif: firmaId == null
            ? null
            : await ref
                  .watch(teklifRepositoryProvider)
                  .firmaninTeklifi(ihaleId, firmaId: firmaId),
      );
    });

/// Formdaki öneri kartı. Hata verse de form çalışır.
final teklifAraligiProvider = FutureProvider.autoDispose
    .family<TeklifAraligi?, String>((ref, ihaleId) {
      ref.watch(kullaniciKimligiProvider);
      return ref.watch(teklifRepositoryProvider).aralik(ihaleId);
    });

/// Teklifler yalnızca ihale kapandıysa doludur (G15, G19).
typedef GelenTeklifler = ({
  IhaleDetayi ihale,
  List<GelenTeklif> teklifler,
  IhaleSonucu? sonuc,
});

/// E17 ve E18
final gelenTekliflerProvider = AsyncNotifierProvider.autoDispose
    .family<GelenTekliflerNotifier, GelenTeklifler, String>(
      GelenTekliflerNotifier.new,
    );

class GelenTekliflerNotifier extends AsyncNotifier<GelenTeklifler> {
  GelenTekliflerNotifier(this.ihaleId);

  final String ihaleId;

  @override
  Future<GelenTeklifler> build() async {
    final ihale = await ref.watch(ihaleDetayiProvider(ihaleId).future);
    if (ihale.ihale.durum != IhaleDurumu.kapali) {
      return (ihale: ihale, teklifler: const <GelenTeklif>[], sonuc: null);
    }
    final depo = ref.watch(teklifRepositoryProvider);
    final teklifler = await depo.ihaleninTeklifleri(ihaleId);
    final sonuc = await depo.ihaleSonucu(ihaleId);
    return (ihale: ihale, teklifler: teklifler, sonuc: sonuc);
  }

  Future<void> kazananSec({
    required String teklifId,
    required String gerekce,
  }) async {
    await ref
        .read(teklifRepositoryProvider)
        .kazananSec(ihaleId, teklifId: teklifId, gerekce: gerekce);
    // İhale detayını izlediği için bu sağlayıcı da yenilenir.
    ref
      ..invalidate(ihalelerimProvider)
      ..invalidate(ihaleDetayiProvider(ihaleId))
      ..anaSayfayiYenile();
  }
}
