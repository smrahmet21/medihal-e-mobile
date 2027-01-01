import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/hatalar.dart';
import '../core/yetkiler.dart';
import '../models/ihale.dart';
import '../models/ihale_detayi.dart';
import '../models/ihale_durumu.dart';
import '../models/oturum.dart';
import '../models/rol.dart';
import '../models/teklif_sonucu.dart';
import '../repositories/ihale_repository.dart';
import 'oturum_provider.dart';
import 'urun_provider.dart';

/// Yüklenen sayfalar tek listede durur.
typedef IhaleSayfalari = ({
  List<Ihale> ihaleler,
  bool devamiVar,

  /// Son denemede devamı okunamadıysa doludur, yüklenenler listede kalır.
  Object? devamHatasi,
});

/// E05 listesi. Her süzgecin durumu ayrıdır, bu yüzden önceki süzgecin geç gelen yanıtı
/// ekrandaki listeye karışmaz.
final ihalelerProvider = AsyncNotifierProvider.autoDispose
    .family<IhalelerNotifier, IhaleSayfalari, IhaleSuzgeci>(
      IhalelerNotifier.new,
    );

class IhalelerNotifier extends AsyncNotifier<IhaleSayfalari> {
  IhalelerNotifier(this.suzgec);

  final IhaleSuzgeci suzgec;

  @override
  Future<IhaleSayfalari> build() async {
    ref.watch(kullaniciKimligiProvider);
    return _ekle(
      const [],
      await ref.watch(ihaleRepositoryProvider).ara(suzgec),
    );
  }

  Future<void> devaminiYukle() async {
    final yuklenen = state.requireValue.ihaleler;
    // Beklerken liste yenilendiyse gelen sayfa artık eskisinin devamıdır.
    bool gecerli() => ref.mounted && identical(state.value?.ihaleler, yuklenen);

    state = AsyncData((ihaleler: yuklenen, devamiVar: true, devamHatasi: null));
    try {
      final sayfa = await ref
          .read(ihaleRepositoryProvider)
          .ara(suzgec, atla: yuklenen.length);
      if (gecerli()) state = AsyncData(_ekle(yuklenen, sayfa));
    } on UygulamaHatasi catch (hata) {
      if (gecerli()) {
        state = AsyncData((
          ihaleler: yuklenen,
          devamiVar: true,
          devamHatasi: hata,
        ));
      }
    }
  }

  IhaleSayfalari _ekle(List<Ihale> onceki, List<Ihale> sayfa) => (
    ihaleler: [...onceki, ...sayfa],
    devamiVar: sayfa.length == IhaleRepository.sayfaBoyu,
    devamHatasi: null,
  );
}

/// E06 ve ihale düzenleme formu kullanır.
final ihaleDetayiProvider = FutureProvider.autoDispose
    .family<IhaleDetayi, String>((ref, id) async {
      ref.watch(kullaniciKimligiProvider);
      final rol = ref.watch(rolumProvider);
      final kurulusId = ref.watch(kurulusIdProvider);
      final ihaleler = ref.watch(ihaleRepositoryProvider);
      final urunler = rol == Rol.firma
          ? await ref.watch(urunlerimProvider.future)
          : const <Never>[];

      final (kayit: (:ihale, :sonucSecildi), :sartlar) = await ihaleler.detay(
        id,
      );
      final sayiGorebilir =
          ihale.kurumId == kurulusId &&
          ihale.durum != IhaleDurumu.yakinda &&
          ref.read(yetkilerProvider).contains(Yetki.ihaleYaz);
      final [
        sorular as int,
        teklifSayisi as int?,
        sonuclar as Map<String, TeklifSonucu>?,
      ] = await Future.wait<Object?>([
        ihaleler.soruSayisi(id),
        // Firma ve denetçi için hiç istenmez (G14).
        if (sayiGorebilir) ihaleler.teklifSayisi(id) else Future.value(),
        if (rol == Rol.firma)
          ihaleler.tekliflerininSonuclari(kurulusId!, ihaleId: id)
        else
          Future.value(),
      ]);
      return (
        ihale: ihale,
        sartlar: sartlar,
        soruSayisi: sorular,
        sonucSecildi: sonucSecildi,
        teklifSayisi: teklifSayisi,
        teklifSonucu: sonuclar?[id],
        uygunUrunVar: urunler.any(
          (urun) => urun.kategori.id == ihale.kategoriId,
        ),
      );
    });

final ihaleDugmeleriProvider = Provider.autoDispose
    .family<Set<IhaleDugmesi>, String>((ref, id) {
      final oturum = ref.watch(oturumProvider).value;
      final detay = ref.watch(ihaleDetayiProvider(id)).value;
      if (oturum is! OturumAcik || detay == null) return const {};
      return ihaleDugmeleri(
        oturum: oturum,
        ihale: detay.ihale,
        uygunUrunVar: detay.uygunUrunVar,
        teklifiVar: detay.teklifSonucu != null,
        sonucSecildi: detay.sonucSecildi,
        teklifVerildi: detay.teklifSayisi != 0,
      );
    });

/// İhale detayındaki takip düğmesinin durumu.
final takipProvider = NotifierProvider.autoDispose
    .family<TakipNotifier, bool, String>(TakipNotifier.new);

class TakipNotifier extends Notifier<bool> {
  TakipNotifier(this.ihaleId);

  final String ihaleId;

  @override
  bool build() =>
      ref.watch(ihaleDetayiProvider(ihaleId)).value?.ihale.takipte ?? false;

  /// Ekranda hemen değişir, kaydedilemezse eski haline döner.
  Future<void> degistir() async {
    final takipte = !state;
    final profilId = ref.read(kullaniciKimligiProvider)!;
    final ihaleler = ref.read(ihaleRepositoryProvider);
    state = takipte;
    try {
      await (takipte
          ? ihaleler.takipEt(ihaleId, profilId: profilId)
          : ihaleler.takibiBirak(ihaleId, profilId: profilId));
    } on UygulamaHatasi {
      if (ref.mounted) state = !takipte;
      rethrow;
    }
    if (ref.mounted) ref.invalidate(takipEttiklerimProvider);
  }
}

typedef TakipEdilen = ({Ihale ihale, bool teklifUyarisi});

/// E24
final takipEttiklerimProvider =
    AsyncNotifierProvider.autoDispose<
      TakipEttiklerimNotifier,
      List<TakipEdilen>
    >(TakipEttiklerimNotifier.new);

class TakipEttiklerimNotifier extends AsyncNotifier<List<TakipEdilen>> {
  @override
  Future<List<TakipEdilen>> build() async {
    ref.watch(kullaniciKimligiProvider);
    final firmaId = ref.watch(kurulusIdProvider);
    if (firmaId == null) return const [];
    final depo = ref.watch(ihaleRepositoryProvider);
    final ihaleler = await depo.takipEdilenler();
    final teklifler = await depo.tekliflerininSonuclari(firmaId);
    return [
      for (final ihale in ihaleler.sirala())
        (
          ihale: ihale,
          teklifUyarisi:
              ihale.durum == IhaleDurumu.acik &&
              ihale.kalanGun <= 3 &&
              !teklifler.containsKey(ihale.id),
        ),
    ];
  }

  /// Kart hemen kalkar, kaydedilemezse geri gelir.
  Future<void> birak(String ihaleId) async {
    final onceki = state.requireValue;
    state = AsyncData([
      for (final kayit in onceki)
        if (kayit.ihale.id != ihaleId) kayit,
    ]);
    try {
      await ref
          .read(ihaleRepositoryProvider)
          .takibiBirak(ihaleId, profilId: ref.read(kullaniciKimligiProvider)!);
    } on UygulamaHatasi {
      if (ref.mounted) state = AsyncData(onceki);
      rethrow;
    }
  }
}

/// Giriş yapmış kurumun ihaleleri. Kurumun ihaledeki bütün işlemleri buradan geçer.
final ihalelerimProvider =
    AsyncNotifierProvider<IhalelerimNotifier, List<SonucluIhale>>(
      IhalelerimNotifier.new,
    );

class IhalelerimNotifier extends AsyncNotifier<List<SonucluIhale>> {
  @override
  Future<List<SonucluIhale>> build() async {
    final kurumId = ref.watch(kurulusIdProvider);
    if (kurumId == null) return const [];
    final kayitlar = await ref
        .watch(ihaleRepositoryProvider)
        .kurumunIhaleleri(kurumId);
    final sonuclar = {
      for (final kayit in kayitlar) kayit.ihale.id: kayit.sonucSecildi,
    };
    return [
      for (final ihale in kayitlar.map((kayit) => kayit.ihale).sirala())
        (ihale: ihale, sonucSecildi: sonuclar[ihale.id]!),
    ];
  }

  /// [id] verilmezse yeni ihale açar. İhalenin kimliğini döndürür.
  Future<String> kaydet(IhaleTaslagi taslak, {String? id}) async {
    final kimlik = await ref
        .read(ihaleRepositoryProvider)
        .kaydet(taslak, id: id);
    _listeleriYenile();
    ref.invalidate(ihaleDetayiProvider(kimlik));
    return kimlik;
  }

  Future<void> iptalEt(String id, {required String neden}) async {
    await ref.read(ihaleRepositoryProvider).iptalEt(id, neden: neden);
    _listeleriYenile();
    ref.invalidate(ihaleDetayiProvider(id));
  }

  /// Açık detay sayfası yenilenmez, yoksa kapanırken "Bu ihale artık yok" yazardı.
  Future<void> sil(String id) async {
    await ref.read(ihaleRepositoryProvider).sil(id);
    _listeleriYenile();
  }

  void _listeleriYenile() {
    ref
      ..invalidateSelf()
      ..invalidate(ihalelerProvider);
  }
}
