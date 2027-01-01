/// Durumu sunucu hesaplar (docs/02 "İhale durumları"), uygulama yalnızca gösterir.
enum IhaleDurumu {
  yakinda('Yakında'),
  acik('Açık'),
  kapali('Kapalı'),
  iptal('İptal');

  const IhaleDurumu(this.ad);

  /// `acik` gibi veritabanı değerinden. Enum adları bu değerlerle aynıdır.
  factory IhaleDurumu.koddan(String kod) => values.byName(kod);

  final String ad;
}
