import '../core/bicim.dart';
import 'hesap_durumu.dart';
import 'rol.dart';

/// Yöneticinin gördüğü hesap. Kullanıcının kendi bilgisi `Profil` sınıfıdır.
final class Kullanici {
  const Kullanici({
    required this.id,
    required this.adSoyad,
    required this.eposta,
    required this.telefon,
    required this.vergiNo,
    required this.rol,
    required this.durum,
    required this.durumNotu,
    required this.kurulusAdi,
    required this.sehirAdi,
    required this.olusturuldu,
  });

  factory Kullanici.fromJson(Map<String, dynamic> json) {
    final kurulus = (json['kurum'] ?? json['firma']) as Map<String, dynamic>?;
    final sehir = kurulus?['sehir'] as Map<String, dynamic>?;
    return Kullanici(
      id: json['id'] as String,
      adSoyad: json['ad_soyad'] as String,
      eposta: json['eposta'] as String,
      telefon: json['telefon'] as String?,
      vergiNo: json['vergi_no'] as String?,
      rol: Rol.koddan(json['rol_kodu'] as String),
      durum: HesapDurumu.koddan(json['durum'] as String),
      durumNotu: json['durum_notu'] as String?,
      kurulusAdi: kurulus?['ad'] as String?,
      sehirAdi: sehir?['ad'] as String?,
      olusturuldu: DateTime.parse(json['olusturuldu'] as String).toLocal(),
    );
  }

  final String id;

  /// Kuruluşta yetkili kişidir.
  final String adSoyad;
  final String eposta;
  final String? telefon;
  final Rol rol;
  final HesapDurumu durum;
  final String? durumNotu;
  final DateTime olusturuldu;

  // Denetçide ve yöneticide boştur.
  final String? vergiNo;
  final String? kurulusAdi;
  final String? sehirAdi;

  /// Kuruluş varsa onun, yoksa kişinin adı.
  String get gorunenAd => kurulusAdi ?? adSoyad;
}

extension KullaniciSuzgeci on Iterable<Kullanici> {
  /// Boş bırakılan süzgeç uygulanmaz. Arama büyük küçük harf ayırmaz.
  List<Kullanici> suz({String arama = '', Rol? rol}) {
    final kelime = turkceKucult(arama.trim());
    return [
      for (final kullanici in this)
        if ((rol == null || kullanici.rol == rol) &&
            [
              kullanici.adSoyad,
              kullanici.kurulusAdi ?? '',
              kullanici.eposta,
            ].any((metin) => turkceKucult(metin).contains(kelime)))
          kullanici,
    ];
  }
}
