/// Hastanenin bilgisi.
final class Kurum {
  const Kurum({
    required this.id,
    required this.ad,
    required this.sehirId,
    required this.sehirAdi,
    required this.adres,
    required this.tanitim,
  });

  factory Kurum.fromJson(Map<String, dynamic> json) => Kurum(
    id: json['id'] as String,
    ad: json['ad'] as String,
    sehirId: json['sehir_id'] as int,
    sehirAdi: (json['sehir'] as Map<String, dynamic>)['ad'] as String,
    adres: json['adres'] as String,
    tanitim: json['tanitim'] as String,
  );

  final String id;
  final String ad;
  final int sehirId;
  final String sehirAdi;

  /// Adres ve tanıtım yazılmadıysa boştur.
  final String adres;
  final String tanitim;
}
