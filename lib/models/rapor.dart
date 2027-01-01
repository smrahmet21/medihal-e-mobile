import 'ihale_durumu.dart';

/// E30'da seçilebilen dönemler. Her biri bugün biter.
enum RaporDonemi {
  son30Gun('Son 30 gün'),
  son6Ay('Son 6 ay'),
  son12Ay('Son 12 ay');

  const RaporDonemi(this.ad);

  final String ad;

  DateTime baslangic(DateTime bugun) => switch (this) {
    son30Gun => DateTime(bugun.year, bugun.month, bugun.day - 30),
    son6Ay => _ayOnce(bugun, 6),
    son12Ay => _ayOnce(bugun, 12),
  };

  /// 31 Ağustos'tan 6 ay öncesi 28 Şubat'tır, 3 Mart'a taşmaz.
  static DateTime _ayOnce(DateTime gun, int ay) {
    final ayinSonu = DateTime(gun.year, gun.month - ay + 1, 0);
    return DateTime(
      ayinSonu.year,
      ayinSonu.month,
      gun.day < ayinSonu.day ? gun.day : ayinSonu.day,
    );
  }
}

typedef KategoriSayisi = ({String ad, String renk, int sayi});

/// [ay] o ayın ilk günüdür.
typedef AySayisi = ({DateTime ay, int sayi});

/// `rapor_ozeti` fonksiyonunun yanıtı. Firma adı ve tutar içermez.
final class RaporOzeti {
  const RaporOzeti({
    required this.toplamIhale,
    required this.durumaGore,
    required this.kategoriyeGore,
    required this.ayaGore,
    required this.kapananIhale,
    required this.sonuclananIhale,
    required this.ortalamaTeklifSayisi,
  });

  factory RaporOzeti.fromJson(Map<String, dynamic> json) => RaporOzeti(
    toplamIhale: json['toplam_ihale'] as int,
    durumaGore: {
      for (final MapEntry(key: kod, value: sayi)
          in (json['duruma_gore'] as Map<String, dynamic>).entries)
        IhaleDurumu.koddan(kod): sayi as int,
    },
    kategoriyeGore: [
      for (final satir in _satirlar(json['kategoriye_gore']))
        (
          ad: satir['ad'] as String,
          renk: satir['renk'] as String,
          sayi: satir['sayi'] as int,
        ),
    ],
    ayaGore: [
      for (final satir in _satirlar(json['aya_gore']))
        (
          ay: DateTime.parse('${satir['ay'] as String}-01'),
          sayi: satir['sayi'] as int,
        ),
    ],
    kapananIhale: json['kapanan_ihale'] as int,
    sonuclananIhale: json['sonuclanan_ihale'] as int,
    ortalamaTeklifSayisi: (json['ortalama_teklif_sayisi'] as num?)?.toDouble(),
  );

  static Iterable<Map<String, dynamic>> _satirlar(Object? liste) =>
      (liste! as List<dynamic>).cast<Map<String, dynamic>>();

  final int toplamIhale;
  final Map<IhaleDurumu, int> durumaGore;

  /// Çok ihalesi olandan başlar.
  final List<KategoriSayisi> kategoriyeGore;

  /// Dönemin bütün ayları, ihalesi olmayanlar da.
  final List<AySayisi> ayaGore;
  final int kapananIhale;
  final int sonuclananIhale;

  /// Yalnızca kapanmış ihalelerden hesaplanır (G14). Kapanan ihale yoksa `null`.
  final double? ortalamaTeklifSayisi;

  /// Kapanmış ihalelerin yüzde kaçında kazanan seçildi? Kapanan ihale yoksa `null`.
  int? get sonuclanmaYuzdesi =>
      kapananIhale == 0 ? null : (sonuclananIhale * 100 / kapananIhale).round();
}
