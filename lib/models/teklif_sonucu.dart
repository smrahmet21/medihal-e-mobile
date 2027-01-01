enum TeklifSonucu {
  bekliyor('Sonuç bekleniyor'),
  kazandi('Kazandı'),
  kaybetti('Kazanamadı');

  const TeklifSonucu(this.ad);

  /// `teklif.sonuc` değerinden. Enum adları bu değerlerle aynıdır.
  factory TeklifSonucu.koddan(String kod) => values.byName(kod);

  final String ad;
}
