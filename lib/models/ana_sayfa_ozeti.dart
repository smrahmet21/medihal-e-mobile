/// `ana_sayfa_ozeti` fonksiyonunun sayıları. Hangi alanların geleceğine, çağıranın rolüne göre
/// veritabanı karar verir.
final class AnaSayfaOzeti {
  const AnaSayfaOzeti(this._sayilar);

  factory AnaSayfaOzeti.fromJson(Map<String, dynamic> json) =>
      AnaSayfaOzeti(json.cast<String, int>());

  final Map<String, int> _sayilar;

  Set<String> get alanlar => _sayilar.keys.toSet();

  int operator [](String alan) => _sayilar[alan]!;
}
