import '../core/bicim.dart';
import 'ihale_durumu.dart';
import 'teklif_sonucu.dart';

/// Bir firmanın bir ihaleye verdiği teklif (G13). `teklif_ozeti` görünümünden okunur.
final class Teklif {
  const Teklif({
    required this.id,
    required this.ihaleId,
    required this.ihaleBasligi,
    required this.ihaleDurumu,
    required this.sonTarih,
    required this.kurumAdi,
    required this.firmaId,
    required this.firmaAdi,
    required this.urunId,
    required this.urunAdi,
    required this.birimFiyatKurus,
    required this.miktar,
    required this.birim,
    required this.toplamKurus,
    required this.teslimGunu,
    required this.aciklama,
    required this.sonuc,
    required this.verildi,
    required this.guncellendi,
  });

  factory Teklif.fromJson(Map<String, dynamic> json) => Teklif(
    id: json['id'] as String,
    ihaleId: json['ihale_id'] as String,
    ihaleBasligi: json['ihale_basligi'] as String,
    ihaleDurumu: IhaleDurumu.koddan(json['ihale_durumu'] as String),
    sonTarih: DateTime.parse(json['son_tarih'] as String),
    kurumAdi: json['kurum_adi'] as String,
    firmaId: json['firma_id'] as String,
    firmaAdi: json['firma_adi'] as String,
    urunId: json['urun_id'] as String,
    urunAdi: json['urun_adi'] as String,
    birimFiyatKurus: json['birim_fiyat_kurus'] as int,
    miktar: json['miktar'] as int,
    birim: json['birim'] as String,
    toplamKurus: json['toplam_kurus'] as int,
    teslimGunu: json['teslim_gunu'] as int,
    aciklama: json['aciklama'] as String,
    sonuc: TeklifSonucu.koddan(json['sonuc'] as String),
    verildi: DateTime.parse(json['verildi'] as String).toLocal(),
    guncellendi: DateTime.parse(json['guncellendi'] as String).toLocal(),
  );

  final String id;
  final String ihaleId;
  final String ihaleBasligi;
  final IhaleDurumu ihaleDurumu;
  final DateTime sonTarih;
  final String kurumAdi;
  final String firmaId;
  final String firmaAdi;
  final String urunId;
  final String urunAdi;
  final int birimFiyatKurus;
  final int miktar;
  final String birim;

  /// Miktar × birim fiyat, veritabanı hesaplar.
  final int toplamKurus;
  final int teslimGunu;
  final String aciklama;
  final TeklifSonucu sonuc;
  final DateTime verildi;
  final DateTime guncellendi;

  /// `48,50 TL / çift`.
  String get birimFiyatMetni => '${paraYaz(birimFiyatKurus)} / $birim';

  String get teslimMetni => '$teslimGunu gün';
}

/// Teklifin ihalenin bir şartına verdiği yanıt (G23).
final class SartYaniti {
  const SartYaniti({
    required this.sartId,
    required this.sira,
    required this.sartMetni,
    required this.karsiliyor,
    required this.aciklama,
  });

  factory SartYaniti.fromJson(Map<String, dynamic> json) {
    final sart = json['ihale_sarti'] as Map<String, dynamic>;
    return SartYaniti(
      sartId: sart['id'] as String,
      sira: sart['sira'] as int,
      sartMetni: sart['metin'] as String,
      karsiliyor: json['karsiliyor'] as bool,
      aciklama: json['aciklama'] as String,
    );
  }

  final String sartId;
  final int sira;
  final String sartMetni;
  final bool karsiliyor;
  final String aciklama;
}

/// E23. Yanıtlar ihaledeki şart sırasındadır.
typedef TeklifDetayi = ({Teklif teklif, List<SartYaniti> yanitlar});

/// E21 formunun gönderdiği bilgiler.
typedef TeklifTaslagi = ({
  String urunId,
  int birimFiyatKurus,
  int teslimGunu,
  String aciklama,
  List<({String sartId, bool karsiliyor, String aciklama})> yanitlar,
});

/// E17 ve E18'deki teklif.
final class GelenTeklif {
  const GelenTeklif(
    this.teklif, {
    required this.sartSayisi,
    required this.karsilanan,
  });

  final Teklif teklif;
  final int sartSayisi;
  final int karsilanan;

  /// `4 şarttan 3'ünü karşılıyor`. İhalenin şartı yoksa `null`.
  String? get sartOzeti => switch (karsilanan) {
    _ when sartSayisi == 0 => null,
    0 => '$sartSayisi şarttan hiçbirini karşılamıyor',
    _ when karsilanan == sartSayisi => 'Bütün şartları karşılıyor',
    _ => "$sartSayisi şarttan $karsilanan'${_ek(karsilanan)} karşılıyor",
  };

  /// Bir ihalede en çok 20 şart olur, ek yalnızca 1-19 için gerekir.
  static String _ek(int sayi) => switch (sayi % 10) {
    1 || 5 || 8 => 'ini',
    2 || 7 => 'sini',
    3 || 4 => 'ünü',
    6 => 'sını',
    _ => 'unu',
  };
}

enum TeklifSirasi {
  fiyat('Fiyat'),
  teslim('Teslim süresi');

  const TeklifSirasi(this.ad);

  final String ad;

  /// Eşitlikte diğer ölçüte, o da eşitse önce verilene bakılır.
  List<GelenTeklif> sirala(Iterable<GelenTeklif> teklifler) {
    final olcutler = <int Function(Teklif)>[
      (teklif) => teklif.birimFiyatKurus,
      (teklif) => teklif.teslimGunu,
    ];
    if (this == teslim) olcutler.setAll(0, olcutler.reversed.toList());
    return teklifler.toList()..sort((a, b) {
      for (final olcut in olcutler) {
        final fark = olcut(a.teklif).compareTo(olcut(b.teklif));
        if (fark != 0) return fark;
      }
      return a.teklif.verildi.compareTo(b.teklif.verildi);
    });
  }
}

/// Kurumun kazanan kararı (G16). Firma bunu okuyamaz, kendi sonucunu [Teklif.sonuc] ile öğrenir.
final class IhaleSonucu {
  const IhaleSonucu({
    required this.ihaleId,
    required this.teklifId,
    required this.gerekce,
    required this.secildi,
  });

  factory IhaleSonucu.fromJson(Map<String, dynamic> json) => IhaleSonucu(
    ihaleId: json['ihale_id'] as String,
    teklifId: json['teklif_id'] as String,
    gerekce: json['gerekce'] as String,
    secildi: DateTime.parse(json['secildi'] as String).toLocal(),
  );

  final String ihaleId;
  final String teklifId;
  final String gerekce;
  final DateTime secildi;
}
