/// Geçmiş ihalelerden hesaplanan birim fiyat önerisi (G17).
final class TeklifAraligi {
  const TeklifAraligi({
    required this.altKurus,
    required this.ortaKurus,
    required this.ustKurus,
    required this.teklifSayisi,
  });

  factory TeklifAraligi.fromJson(Map<String, dynamic> json) => TeklifAraligi(
    altKurus: json['alt'] as int,
    ortaKurus: json['orta'] as int,
    ustKurus: json['ust'] as int,
    teklifSayisi: json['teklif_sayisi'] as int,
  );

  final int altKurus;
  final int ortaKurus;
  final int ustKurus;
  final int teklifSayisi;

  /// Fiyat aralığın dışındaysa formdaki uyarı. Gönderme engellenmez.
  String? uyari(int birimFiyatKurus) => switch (birimFiyatKurus) {
    _ when birimFiyatKurus < altKurus => 'Fiyatınız önerilen aralığın altında.',
    _ when birimFiyatKurus > ustKurus => 'Fiyatınız önerilen aralığın üstünde.',
    _ => null,
  };
}
