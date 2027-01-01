enum Rol {
  yonetici('Yönetici'),
  kurum('Kurum'),
  firma('Firma'),
  denetci('Denetçi');

  const Rol(this.ad);

  /// `profil.rol_kodu` değerinden. Enum adları bu değerlerle aynıdır.
  factory Rol.koddan(String kod) => values.byName(kod);

  final String ad;
}
