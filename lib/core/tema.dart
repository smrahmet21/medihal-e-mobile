import 'package:material_ui/material_ui.dart';

/// Renk tablosu docs/05 "Renkler" bölümündedir, web sürümüyle aynıdır.
abstract final class Renkler {
  static const koyu = Color(0xFF0B4A4F);
  static const ana = Color(0xFF0F6B70);
  static const vurgu = Color(0xFFD8432B);
  static const zemin = Color(0xFFF3F8F8);
  static const acik = Color(0xFFE4F2F1);
  static const yazi = Color(0xFF142528);
  static const soluk = Color(0xFF4C6063);
  static const cizgi = Color(0xFFC9D8D8);

  /// Kategori formunda seçilebilen renkler ve adları (docs/04 "Sabit kategoriler").
  static const kategoriler = <String, String>{
    '#0F6B70': 'Turkuaz',
    '#1F5A9C': 'Mavi',
    '#6A3F9C': 'Mor',
    '#2C7038': 'Yeşil',
    '#9A4D08': 'Kahverengi',
    '#A3305A': 'Pembe',
  };

  /// Kategori rengi veritabanında `#0F6B70` biçiminde saklanır.
  static Color koddan(String kod) =>
      Color(0xFF000000 | int.parse(kod.substring(1), radix: 16));
}

typedef EtiketRengi = ({Color zemin, Color yazi});

/// İhale durumu etiketlerinin renkleri. İptal renkleri hata kutusunda da kullanılır.
final class DurumRenkleri extends ThemeExtension<DurumRenkleri> {
  const DurumRenkleri({
    this.acik = (zemin: const Color(0xFFD6F0DC), yazi: const Color(0xFF125427)),
    this.yakinda = (
      zemin: const Color(0xFFFDEAC4),
      yazi: const Color(0xFF6B4300),
    ),
    this.kapali = (
      zemin: const Color(0xFFE4E7E8),
      yazi: const Color(0xFF3F4B4D),
    ),
    this.iptal = (
      zemin: const Color(0xFFFDE4DF),
      yazi: const Color(0xFF8A1F0D),
    ),
  });

  final EtiketRengi acik;
  final EtiketRengi yakinda;
  final EtiketRengi kapali;
  final EtiketRengi iptal;

  static DurumRenkleri of(BuildContext context) =>
      Theme.of(context).extension<DurumRenkleri>()!;

  // Uygulamada tek tema var, renkler arasında geçiş yapılmaz.
  @override
  DurumRenkleri copyWith() => this;

  @override
  DurumRenkleri lerp(DurumRenkleri? other, double t) => this;
}

ThemeData uygulamaTemasi() {
  const durumRenkleri = DurumRenkleri();
  final renkler = ColorScheme.fromSeed(seedColor: Renkler.ana).copyWith(
    primary: Renkler.ana,
    onPrimary: Colors.white,
    secondary: Renkler.vurgu,
    onSecondary: Colors.white,
    secondaryContainer: Renkler.acik,
    onSecondaryContainer: Renkler.yazi,
    error: durumRenkleri.iptal.yazi,
    errorContainer: durumRenkleri.iptal.zemin,
    onErrorContainer: durumRenkleri.iptal.yazi,
    surface: Colors.white,
    onSurface: Renkler.yazi,
    onSurfaceVariant: Renkler.soluk,
    outline: Renkler.soluk,
    outlineVariant: Renkler.cizgi,
  );

  const dugmeBoyutu = Size(64, 48);
  const dugmeYazisi = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  final dugmeSekli = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(10),
  );

  return ThemeData(
    colorScheme: renkler,
    scaffoldBackgroundColor: Renkler.zemin,
    extensions: const [durumRenkleri],
    appBarTheme: const AppBarThemeData(
      backgroundColor: Renkler.koyu,
      foregroundColor: Colors.white,
      scrolledUnderElevation: 0,
    ),
    // Ekrandaki tek ana düğme dolu, ikincil düğmeler çerçevelidir.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Renkler.vurgu,
        foregroundColor: Colors.white,
        minimumSize: dugmeBoyutu,
        textStyle: dugmeYazisi,
        shape: dugmeSekli,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Renkler.ana,
        side: const BorderSide(color: Renkler.ana),
        minimumSize: dugmeBoyutu,
        textStyle: dugmeYazisi,
        shape: dugmeSekli,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Renkler.ana,
        minimumSize: dugmeBoyutu,
        textStyle: dugmeYazisi,
        shape: dugmeSekli,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Renkler.cizgi),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    inputDecorationTheme: const InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Renkler.acik,
      iconTheme: WidgetStateProperty.resolveWith(
        (durumlar) => IconThemeData(color: _sekmeRengi(durumlar)),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (durumlar) => TextStyle(
          fontSize: 12,
          fontWeight: durumlar.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: _sekmeRengi(durumlar),
        ),
      ),
    ),
    // Üst çubuğun içindeki sekmeler.
    tabBarTheme: const TabBarThemeData(
      labelColor: Colors.white,
      unselectedLabelColor: Renkler.acik,
      indicatorColor: Colors.white,
      dividerColor: Colors.transparent,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Renkler.vurgu,
      foregroundColor: Colors.white,
      extendedTextStyle: dugmeYazisi,
    ),
    badgeTheme: const BadgeThemeData(
      backgroundColor: Renkler.vurgu,
      textColor: Colors.white,
    ),
  );
}

Color _sekmeRengi(Set<WidgetState> durumlar) =>
    durumlar.contains(WidgetState.selected) ? Renkler.ana : Renkler.soluk;
