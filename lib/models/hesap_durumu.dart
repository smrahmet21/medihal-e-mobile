/// Yeni hesap `beklemede` başlar, yönetici onaylayınca `onayli` olur (G20).
enum HesapDurumu {
  beklemede('Onay bekliyor'),
  onayli('Onaylı'),
  askida('Askıda');

  const HesapDurumu(this.ad);

  /// `profil.durum` değerinden. Enum adları bu değerlerle aynıdır.
  factory HesapDurumu.koddan(String kod) => values.byName(kod);

  final String ad;
}
