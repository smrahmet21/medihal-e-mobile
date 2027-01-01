final class Kategori {
  const Kategori({
    required this.id,
    required this.ad,
    required this.renk,
    required this.gorsel,
    required this.aktif,
  });

  factory Kategori.fromJson(Map<String, dynamic> json) => Kategori(
    id: json['id'] as int,
    ad: json['ad'] as String,
    renk: json['renk'] as String,
    gorsel: json['gorsel'] as String?,
    aktif: json['aktif'] as bool,
  );

  final int id;
  final String ad;

  /// `#0F6B70` biçiminde.
  final String renk;

  /// `assets/gorsel/` içindeki dosya adı.
  final String? gorsel;

  /// Pasif kategori yeni kayıtlarda seçilemez, eski kayıtlarda görünür.
  final bool aktif;
}
