import '../core/yetkiler.dart';
import 'rol.dart';

/// `yetki` tablosunun satırı. Kodların kendisi `Yetki` sınıfındadır.
final class YetkiTanimi {
  const YetkiTanimi({required this.kod, required this.ad, required this.modul});

  factory YetkiTanimi.fromJson(Map<String, dynamic> json) => YetkiTanimi(
    kod: json['kod'] as String,
    ad: json['ad'] as String,
    modul: json['modul'] as String,
  );

  final String kod;

  /// `İhale açma ve düzenleme`.
  final String ad;

  /// Ekrandaki grubu: İhale, Soru, Teklif, Firma ve ürün, Yönetim veya İzleme.
  final String modul;
}

/// Her rolün açık olan yetki kodları.
typedef RolYetkileri = Map<Rol, Set<String>>;

/// Yetkinin verilebileceği roller, docs/06 sırasıyla. Ekranda diğerleri listelenmez.
/// Asıl kontrol veritabanındaki `rol_yetkisi_degistir` içindedir (G22).
const verilebilirRoller = <String, Set<Rol>>{
  Yetki.ihaleOku: {Rol.yonetici, Rol.kurum, Rol.firma, Rol.denetci},
  Yetki.ihaleYaz: {Rol.kurum},
  Yetki.soruSor: {Rol.firma},
  Yetki.soruYanitla: {Rol.kurum},
  Yetki.teklifVer: {Rol.firma},
  Yetki.teklifIncele: {Rol.kurum, Rol.denetci},
  Yetki.kazananSec: {Rol.kurum},
  Yetki.urunYaz: {Rol.firma},
  Yetki.takipYaz: {Rol.firma},
  Yetki.firmaOku: {Rol.yonetici, Rol.kurum, Rol.firma, Rol.denetci},
  Yetki.kullaniciYonet: {Rol.yonetici},
  Yetki.rolYonet: {Rol.yonetici},
  Yetki.kategoriYonet: {Rol.yonetici},
  Yetki.kayitOku: {Rol.yonetici, Rol.denetci},
  Yetki.raporOku: {Rol.yonetici, Rol.denetci},
};

/// Kaldırılırsa kimse geri veremez (G22).
bool kilitliMi(Rol rol, String yetki) =>
    rol == Rol.yonetici &&
    (yetki == Yetki.rolYonet || yetki == Yetki.kullaniciYonet);

/// Role verilebilecek yetkiler, modüle göre gruplu.
Map<String, List<YetkiTanimi>> moduleGore(
  Iterable<YetkiTanimi> yetkiler,
  Rol rol,
) {
  final tanimlar = {for (final yetki in yetkiler) yetki.kod: yetki};
  final gruplar = <String, List<YetkiTanimi>>{};
  for (final MapEntry(key: kod, value: roller) in verilebilirRoller.entries) {
    final yetki = tanimlar[kod];
    if (yetki != null && roller.contains(rol)) {
      (gruplar[yetki.modul] ??= []).add(yetki);
    }
  }
  return gruplar;
}
