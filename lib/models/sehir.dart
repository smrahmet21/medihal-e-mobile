final class Sehir {
  const Sehir({required this.id, required this.ad});

  factory Sehir.fromJson(Map<String, dynamic> json) =>
      Sehir(id: json['id'] as int, ad: json['ad'] as String);

  /// Plaka kodu.
  final int id;
  final String ad;
}
