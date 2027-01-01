import '../core/yetkiler.dart';
import 'ihale.dart';
import 'ihale_durumu.dart';
import 'oturum.dart';
import 'rol.dart';
import 'teklif_sonucu.dart';

/// E06 ekranının gösterdiği her şey.
typedef IhaleDetayi = ({
  Ihale ihale,
  List<IhaleSarti> sartlar,
  int soruSayisi,
  bool sonucSecildi,

  /// Yalnızca ihaleyi açan kurumda doludur (G14).
  int? teklifSayisi,

  /// Firmanın kendi teklifinin sonucu. Teklif vermediyse boştur.
  TeklifSonucu? teklifSonucu,

  /// Firmanın ihalenin kategorisinde ürünü var mı (G10)?
  bool uygunUrunVar,
});

enum IhaleDugmesi {
  teklifVer,
  teklifiDuzenle,
  urunEkle,
  takip,
  duzenle,
  sil,
  iptalEt,
  teklifleriGor,
  kazananSec,
}

/// E06'da bu oturuma görünen düğmeler (docs/modules/tender.md "E06 İhale Detayı" tablosu).
/// Yalnızca kolaylıktır, asıl kontrol veritabanındadır (K2).
Set<IhaleDugmesi> ihaleDugmeleri({
  required OturumAcik oturum,
  required Ihale ihale,
  bool uygunUrunVar = false,
  bool teklifiVar = false,
  bool sonucSecildi = false,
  bool teklifVerildi = true,
}) {
  final OturumAcik(:rol, :yetkiler, :kurulusId) = oturum;
  final benim = rol == Rol.kurum && ihale.kurumId == kurulusId;
  final yazabilir = benim && yetkiler.contains(Yetki.ihaleYaz);
  final inceleyebilir = yetkiler.contains(Yetki.teklifIncele);

  return switch (ihale.durum) {
    IhaleDurumu.acik when rol == Rol.firma => {
      if (!uygunUrunVar && !teklifiVar) ...{
        if (yetkiler.contains(Yetki.urunYaz)) IhaleDugmesi.urunEkle, // G10
      } else ...{
        if (yetkiler.contains(Yetki.teklifVer))
          teklifiVar ? IhaleDugmesi.teklifiDuzenle : IhaleDugmesi.teklifVer,
        if (yetkiler.contains(Yetki.takipYaz)) IhaleDugmesi.takip,
      },
    },
    IhaleDurumu.acik when yazabilir => {IhaleDugmesi.iptalEt}, // G19
    IhaleDurumu.yakinda when yazabilir => {
      IhaleDugmesi.duzenle,
      IhaleDugmesi.sil,
    }, // G18
    IhaleDurumu.kapali when inceleyebilir && (benim || rol == Rol.denetci) => {
      IhaleDugmesi.teklifleriGor, // G15, G25
      if (benim &&
          teklifVerildi &&
          !sonucSecildi &&
          yetkiler.contains(Yetki.kazananSec))
        IhaleDugmesi.kazananSec, // G16
    },
    _ => const {},
  };
}
