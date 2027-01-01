import 'hesap_durumu.dart';
import 'rol.dart';

/// Uygulamanın kime neyi göstereceğini belirleyen üç hal.
sealed class Oturum {
  const Oturum();
}

final class OturumYok extends Oturum {
  const OturumYok();
}

/// Giriş yapılmış ama hesap onaysız veya askıda (G20).
final class OturumBekliyor extends Oturum {
  const OturumBekliyor(this.durum, this.not);

  final HesapDurumu durum;

  /// Yöneticinin yazdığı neden.
  final String? not;
}

final class OturumAcik extends Oturum {
  const OturumAcik(this.rol, this.yetkiler, {this.kurulusId});

  final Rol rol;

  /// Rolün `rol_yetki` tablosundaki yetki kodları (G22).
  final Set<String> yetkiler;

  /// Hesabın `kurum` veya `firma` satırının kimliği. Denetçide ve yöneticide boştur.
  final String? kurulusId;
}
