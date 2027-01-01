/// Bildirimin konusu. Kodlar `bildirim.tur` sütunundaki değerlerdir.
enum BildirimTuru {
  yeniIhale('yeni_ihale'),
  sonuc('sonuc'),
  soru('soru'),
  iptal('iptal'),
  hesap('hesap'),

  /// Uygulamanın bu sürümünün tanımadığı tür. Liste bozulmaz, genel simgeyle gösterilir.
  diger('');

  const BildirimTuru(this.kod);

  factory BildirimTuru.koddan(String kod) =>
      values.firstWhere((tur) => tur.kod == kod, orElse: () => diger);

  final String kod;
}

final class Bildirim {
  const Bildirim({
    required this.id,
    required this.ihaleId,
    required this.tur,
    required this.metin,
    required this.okundu,
    required this.olusturuldu,
  });

  factory Bildirim.fromJson(Map<String, dynamic> json) => Bildirim(
    id: json['id'] as String,
    ihaleId: json['ihale_id'] as String?,
    tur: BildirimTuru.koddan(json['tur'] as String),
    metin: json['metin'] as String,
    okundu: json['okundu'] as bool,
    olusturuldu: DateTime.parse(json['olusturuldu'] as String).toLocal(),
  );

  final String id;

  /// Hesap bildiriminde boştur.
  final String? ihaleId;
  final BildirimTuru tur;
  final String metin;
  final bool okundu;
  final DateTime olusturuldu;

  Bildirim okunmus() => Bildirim(
    id: id,
    ihaleId: ihaleId,
    tur: tur,
    metin: metin,
    okundu: true,
    olusturuldu: olusturuldu,
  );
}
