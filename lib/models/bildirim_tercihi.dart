/// Kapatılabilen bildirim türleri. İptal ve hesap bildirimleri her zaman gelir.
enum TercihTuru { yeniIhale, sonuc, soru }

final class BildirimTercihi {
  const BildirimTercihi({
    required this.yeniIhale,
    required this.sonuc,
    required this.soru,
  });

  factory BildirimTercihi.fromJson(Map<String, dynamic> json) =>
      BildirimTercihi(
        yeniIhale: json['yeni_ihale'] as bool,
        sonuc: json['sonuc'] as bool,
        soru: json['soru'] as bool,
      );

  final bool yeniIhale;
  final bool sonuc;
  final bool soru;

  bool acikMi(TercihTuru tur) => switch (tur) {
    TercihTuru.yeniIhale => yeniIhale,
    TercihTuru.sonuc => sonuc,
    TercihTuru.soru => soru,
  };

  BildirimTercihi degistir(TercihTuru tur, {required bool acik}) =>
      BildirimTercihi(
        yeniIhale: tur == TercihTuru.yeniIhale ? acik : yeniIhale,
        sonuc: tur == TercihTuru.sonuc ? acik : sonuc,
        soru: tur == TercihTuru.soru ? acik : soru,
      );
}
