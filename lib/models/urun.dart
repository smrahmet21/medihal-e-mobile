import 'kategori.dart';

/// Firmanın sattığı ürün.
final class Urun {
  const Urun({
    required this.id,
    required this.firmaId,
    required this.kategori,
    required this.ad,
    required this.aciklama,
  });

  factory Urun.fromJson(Map<String, dynamic> json) => Urun(
    id: json['id'] as String,
    firmaId: json['firma_id'] as String,
    kategori: Kategori.fromJson(json['kategori'] as Map<String, dynamic>),
    ad: json['ad'] as String,
    aciklama: json['aciklama'] as String,
  );

  final String id;
  final String firmaId;
  final Kategori kategori;
  final String ad;
  final String aciklama;
}
