import '../core/bicim.dart';
import 'kategori.dart';
import 'urun.dart';

typedef FirmaDetayi = ({Firma firma, List<Urun> urunler});

final class Firma {
  const Firma({
    required this.id,
    required this.ad,
    required this.sehirId,
    required this.sehirAdi,
    required this.tanitim,
    required this.kategoriler,
    required this.urunSayisi,
  });

  /// `urun` ilişkisi her ürünün kategorisiyle gelir, kategoriler bundan toplanır.
  factory Firma.fromJson(Map<String, dynamic> json) {
    final urunler = json['urun'] as List<dynamic>;
    final kategoriler = <int, Kategori>{};
    for (final urun in urunler.cast<Map<String, dynamic>>()) {
      final kategori = Kategori.fromJson(
        urun['kategori'] as Map<String, dynamic>,
      );
      kategoriler[kategori.id] = kategori;
    }
    return Firma(
      id: json['id'] as String,
      ad: json['ad'] as String,
      sehirId: json['sehir_id'] as int,
      sehirAdi: (json['sehir'] as Map<String, dynamic>)['ad'] as String,
      tanitim: json['tanitim'] as String,
      kategoriler: kategoriler.values.toList()
        ..sort((a, b) => turkceKarsilastir(a.ad, b.ad)),
      urunSayisi: urunler.length,
    );
  }

  final String id;
  final String ad;
  final int sehirId;
  final String sehirAdi;

  /// Firma yazmadıysa boştur.
  final String tanitim;

  /// Ürünlerinin kategorileri, her biri bir kez.
  final List<Kategori> kategoriler;
  final int urunSayisi;
}

extension FirmaSuzgeci on Iterable<Firma> {
  /// Boş bırakılan süzgeç uygulanmaz. Arama büyük küçük harf ayırmaz.
  List<Firma> suz({String arama = '', int? kategoriId, int? sehirId}) {
    final kelime = turkceKucult(arama.trim());
    return [
      for (final firma in this)
        if (turkceKucult(firma.ad).contains(kelime) &&
            (sehirId == null || firma.sehirId == sehirId) &&
            (kategoriId == null ||
                firma.kategoriler.any((k) => k.id == kategoriId)))
          firma,
    ];
  }
}
