/// İhalede istenebilecek ürün. Firmanın kendi yazdığı ürün `Urun` sınıfıdır.
final class UrunTuru {
  const UrunTuru({
    required this.id,
    required this.kategoriId,
    required this.ad,
    required this.birim,
    required this.gorsel,
    required this.aktif,
  });

  factory UrunTuru.fromJson(Map<String, dynamic> json) => UrunTuru(
    id: json['id'] as int,
    kategoriId: json['kategori_id'] as int,
    ad: json['ad'] as String,
    birim: json['birim'] as String,
    gorsel: json['gorsel'] as String?,
    aktif: json['aktif'] as bool,
  );

  /// Veritabanının kabul ettiği birimler.
  static const birimler = ['adet', 'çift', 'kutu', 'şişe'];

  final int id;
  final int kategoriId;
  final String ad;

  /// Miktarın birimi, [birimler] içinden biri.
  final String birim;

  /// `assets/gorsel/` içindeki dosya adı.
  final String? gorsel;
  final bool aktif;
}
