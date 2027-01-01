import '../core/bicim.dart';
import 'ihale_durumu.dart';

/// `ihale_ozeti` görünümünün satırı. Durum ve kalan gün sunucudan gelir, burada hesaplanmaz.
final class Ihale {
  const Ihale({
    required this.id,
    required this.kurumId,
    required this.kurumAdi,
    required this.sehirAdi,
    required this.kategoriId,
    required this.kategoriAdi,
    required this.kategoriRengi,
    required this.urunTuruId,
    required this.urunAdi,
    required this.birim,
    required this.gorsel,
    required this.baslik,
    required this.aciklama,
    required this.miktar,
    required this.yayinTarihi,
    required this.sonTarih,
    required this.durum,
    required this.kalanGun,
    required this.iptalNedeni,
    required this.takipte,
  });

  factory Ihale.fromJson(Map<String, dynamic> json) => Ihale(
    id: json['id'] as String,
    kurumId: json['kurum_id'] as String,
    kurumAdi: json['kurum_adi'] as String,
    sehirAdi: json['sehir_adi'] as String,
    kategoriId: json['kategori_id'] as int,
    kategoriAdi: json['kategori_adi'] as String,
    kategoriRengi: json['kategori_rengi'] as String,
    urunTuruId: json['urun_turu_id'] as int,
    urunAdi: json['urun_adi'] as String,
    birim: json['birim'] as String,
    gorsel: json['gorsel'] as String?,
    baslik: json['baslik'] as String,
    aciklama: json['aciklama'] as String,
    miktar: json['miktar'] as int,
    yayinTarihi: DateTime.parse(json['yayin_tarihi'] as String),
    sonTarih: DateTime.parse(json['son_tarih'] as String),
    durum: IhaleDurumu.koddan(json['durum'] as String),
    kalanGun: json['kalan_gun'] as int,
    iptalNedeni: json['iptal_nedeni'] as String?,
    takipte: json['takipte'] as bool,
  );

  final String id;
  final String kurumId;
  final String kurumAdi;
  final String sehirAdi;
  final int kategoriId;
  final String kategoriAdi;

  /// `#0F6B70` biçiminde.
  final String kategoriRengi;
  final int urunTuruId;
  final String urunAdi;

  /// Miktarın birimi: çift, adet, kutu veya şişe.
  final String birim;

  /// Ürün türünün, yoksa kategorinin görseli.
  final String? gorsel;
  final String baslik;
  final String aciklama;
  final int miktar;
  final DateTime yayinTarihi;
  final DateTime sonTarih;
  final IhaleDurumu durum;

  /// Son tarihe kaç gün var? Son gün 0, kapanınca eksidir.
  final int kalanGun;

  /// Yalnızca iptal edilen ihalede doludur.
  final String? iptalNedeni;

  /// Giriş yapan kullanıcı takip ediyor mu?
  final bool takipte;

  /// `5.000 çift`.
  String get miktarMetni => '${sayiYaz(miktar)} $birim';

  /// Kartta durumun yanında yazan süre.
  String get zamanMetni => switch (durum) {
    IhaleDurumu.acik => switch (kalanGun) {
      0 => 'Bugün son gün',
      1 => 'Yarın son gün',
      _ => 'Son $kalanGun gün',
    },
    IhaleDurumu.yakinda => 'Yayın: ${tarihYaz(yayinTarihi)}',
    IhaleDurumu.kapali ||
    IhaleDurumu.iptal => 'Son tarih: ${tarihYaz(sonTarih)}',
  };
}

final class IhaleSarti {
  const IhaleSarti({required this.id, required this.sira, required this.metin});

  factory IhaleSarti.fromJson(Map<String, dynamic> json) => IhaleSarti(
    id: json['id'] as String,
    sira: json['sira'] as int,
    metin: json['metin'] as String,
  );

  final String id;
  final int sira;
  final String metin;
}

/// E05 süzgeci. Boş bırakılan alan uygulanmaz.
/// Kayıt türü değeriyle karşılaştırılır, aynı süzgeç aynı listeyi verir.
typedef IhaleSuzgeci = ({
  String kelime,
  IhaleDurumu? durum,
  int? kategoriId,
  int? sehirId,
});

/// Liste ilk açıldığında ve süzgeçler temizlenince.
const IhaleSuzgeci varsayilanSuzgec = (
  kelime: '',
  durum: IhaleDurumu.acik,
  kategoriId: null,
  sehirId: null,
);

/// İhale formunun gönderdiği bilgiler.
typedef IhaleTaslagi = ({
  String baslik,
  String aciklama,
  int kategoriId,
  int urunTuruId,
  int miktar,
  DateTime yayinTarihi,
  DateTime sonTarih,
  List<String> sartlar,
});

/// [sonucSecildi], teklifleri inceleyebilen hesap için doğrudur. Diğerlerinde hep `false` olur.
typedef SonucluIhale = ({Ihale ihale, bool sonucSecildi});

extension SonucBekleme on SonucluIhale {
  /// Kapandı ama kazananı seçilmedi.
  bool get sonucBekliyor => ihale.durum == IhaleDurumu.kapali && !sonucSecildi;
}

extension IhaleSirasi on Iterable<Ihale> {
  /// Açık ve yakında olanlar son tarihi yakın olandan, bitenler en son bitenden başlar.
  List<Ihale> sirala() => toList()
    ..sort((a, b) {
      final (ilk, ikinci) = (a._bitti, b._bitti);
      if (ilk != ikinci) return ilk ? 1 : -1;
      final tarih = a.sonTarih.compareTo(b.sonTarih);
      if (tarih != 0) return ilk ? -tarih : tarih;
      return a.id.compareTo(b.id);
    });
}

extension on Ihale {
  bool get _bitti => switch (durum) {
    IhaleDurumu.acik || IhaleDurumu.yakinda => false,
    IhaleDurumu.kapali || IhaleDurumu.iptal => true,
  };
}
