/// `yetki` tablosundaki kodlar (docs/06 "Yetkiler").
abstract final class Yetki {
  static const ihaleOku = 'ihale.oku';
  static const ihaleYaz = 'ihale.yaz';
  static const soruSor = 'soru.sor';
  static const soruYanitla = 'soru.yanitla';
  static const teklifVer = 'teklif.ver';
  static const teklifIncele = 'teklif.incele';
  static const kazananSec = 'kazanan.sec';
  static const urunYaz = 'urun.yaz';
  static const takipYaz = 'takip.yaz';
  static const firmaOku = 'firma.oku';
  static const kullaniciYonet = 'kullanici.yonet';
  static const rolYonet = 'rol.yonet';
  static const kategoriYonet = 'kategori.yonet';
  static const kayitOku = 'kayit.oku';
  static const raporOku = 'rapor.oku';
}

/// Onaylı hesabın açabileceği adresler ve her birinin istediği yetki.
/// Birden çok yetki yazıyorsa biri yeter, boşsa yetki gerekmez.
/// Burada olmayan adres açılmaz, bu yüzden yeni ekran önce bu tabloya yazılır.
const adresYetkileri = <String, Set<String>>{
  '/ana-sayfa': {},
  '/ihaleler': {Yetki.ihaleOku},
  '/ihaleler/:id': {Yetki.ihaleOku},
  '/ihaleler/:id/sorular': {Yetki.ihaleOku},
  '/ihaleler/:id/teklifler': {Yetki.teklifIncele},
  '/ihaleler/:id/kazanan': {Yetki.kazananSec},
  '/ihaleler/:id/teklif': {Yetki.teklifVer},
  '/firmalar': {Yetki.firmaOku},
  '/firmalar/:id': {Yetki.firmaOku},
  '/bildirimler': {},
  '/profil': {},
  '/profil/duzenle': {},
  '/ayarlar': {},
  '/ayarlar/sifre': {},
  '/ihalelerim': {Yetki.ihaleYaz},
  '/ihalelerim/yeni': {Yetki.ihaleYaz},
  '/ihalelerim/:id/duzenle': {Yetki.ihaleYaz},
  '/urunlerim': {Yetki.urunYaz},
  '/urunlerim/yeni': {Yetki.urunYaz},
  '/urunlerim/:id': {Yetki.urunYaz},
  '/tekliflerim': {Yetki.teklifVer},
  '/teklifler/:id': {Yetki.teklifVer, Yetki.teklifIncele},
  '/takip': {Yetki.takipYaz},
  '/yonetim/kullanicilar': {Yetki.kullaniciYonet},
  '/yonetim/kullanicilar/:id': {Yetki.kullaniciYonet},
  '/yonetim/roller': {Yetki.rolYonet},
  '/yonetim/kategoriler': {Yetki.kategoriYonet},
  '/denetim/kayitlar': {Yetki.kayitOku},
  '/raporlar': {Yetki.raporOku},
};

/// Onaylı hesap bu adresi açabilir mi? Yalnızca gezinme içindir, asıl kontrol veritabanındadır (K2).
bool adresAcikMi(String yol, Set<String> yetkiler) {
  for (final MapEntry(key: kalip, value: gereken) in adresYetkileri.entries) {
    if (_uyar(kalip, yol)) {
      return gereken.isEmpty || gereken.any(yetkiler.contains);
    }
  }
  return false;
}

bool _uyar(String kalip, String yol) {
  final beklenen = kalip.split('/');
  final gelen = yol.split('/');
  if (beklenen.length != gelen.length) return false;
  for (var i = 0; i < beklenen.length; i++) {
    final uygun = beklenen[i].startsWith(':')
        ? gelen[i].isNotEmpty
        : gelen[i] == beklenen[i];
    if (!uygun) return false;
  }
  return true;
}
