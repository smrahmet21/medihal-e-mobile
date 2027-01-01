/// Soruyu soran firma bilerek yoktur: kimse, ihalenin kurumu bile göremez (G24).
final class IhaleSorusu {
  const IhaleSorusu({
    required this.id,
    required this.soru,
    required this.yanit,
    required this.soruldu,
    required this.yanitlandi,
    required this.benim,
  });

  factory IhaleSorusu.fromJson(Map<String, dynamic> json) => IhaleSorusu(
    id: json['id'] as String,
    soru: json['soru'] as String,
    yanit: json['yanit'] as String?,
    soruldu: DateTime.parse(json['soruldu'] as String).toLocal(),
    yanitlandi: switch (json['yanitlandi']) {
      final String zaman => DateTime.parse(zaman).toLocal(),
      _ => null,
    },
    benim: json['benim'] as bool,
  );

  final String id;
  final String soru;
  final DateTime soruldu;

  // Yanıtlanana kadar boştur.
  final String? yanit;
  final DateTime? yanitlandi;

  /// Soruyu giriş yapan firma mı sordu?
  final bool benim;
}
