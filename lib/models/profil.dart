import 'firma.dart';
import 'hesap_durumu.dart';
import 'kurum.dart';
import 'rol.dart';

/// Profil ekranlarının gösterdiği bilgi. Hesap kurumsa [kurum], firmaysa [firma] doludur.
typedef ProfilAyrintisi = ({Profil profil, Kurum? kurum, Firma? firma});

final class Profil {
  const Profil({
    required this.id,
    required this.rol,
    required this.adSoyad,
    required this.eposta,
    required this.telefon,
    required this.vergiNo,
    required this.durum,
    required this.durumNotu,
  });

  factory Profil.fromJson(Map<String, dynamic> json) => Profil(
    id: json['id'] as String,
    rol: Rol.koddan(json['rol_kodu'] as String),
    adSoyad: json['ad_soyad'] as String,
    eposta: json['eposta'] as String,
    telefon: json['telefon'] as String?,
    vergiNo: json['vergi_no'] as String?,
    durum: HesapDurumu.koddan(json['durum'] as String),
    durumNotu: json['durum_notu'] as String?,
  );

  final String id;
  final Rol rol;
  final String adSoyad;
  final String eposta;
  final String? telefon;

  /// Denetçide ve yöneticide boştur.
  final String? vergiNo;
  final HesapDurumu durum;
  final String? durumNotu;
}
