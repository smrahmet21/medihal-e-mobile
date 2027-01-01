/// Kimin ne zaman ne yaptığı. Fiyat içermez (G26).
final class IslemKaydi {
  const IslemKaydi({
    required this.id,
    required this.yapanAdi,
    required this.islem,
    required this.ihaleId,
    required this.aciklama,
    required this.zaman,
  });

  factory IslemKaydi.fromJson(Map<String, dynamic> json) => IslemKaydi(
    id: json['id'] as String,
    yapanAdi: json['yapan_adi'] as String,
    islem: json['islem'] as String,
    ihaleId: json['ihale_id'] as String?,
    aciklama: json['aciklama'] as String,
    zaman: DateTime.parse(json['zaman'] as String).toLocal(),
  );

  final String id;
  final String yapanAdi;

  /// `ihale.iptal` gibi işlem kodu.
  final String islem;

  /// Kayıt bir ihaleyle ilgili değilse veya ihale silindiyse boştur.
  final String? ihaleId;
  final String aciklama;
  final DateTime zaman;

  /// Bilinmeyen kod olduğu gibi yazılır.
  String get islemAdi => islemAdlari[islem] ?? islem;
}

/// İşlem kodları (docs/modules/reporting.md "Kaydedilen işlemler") ve ekranda yazan adları.
const islemAdlari = <String, String>{
  'ihale.ekle': 'İhale açıldı',
  'ihale.duzenle': 'İhale düzenlendi',
  'ihale.sil': 'İhale silindi',
  'ihale.iptal': 'İhale iptal edildi',
  'teklif.ver': 'Teklif verildi',
  'teklif.degistir': 'Teklif değiştirildi',
  'teklif.geri_cek': 'Teklif geri çekildi',
  'kazanan.sec': 'Kazanan seçildi',
  'hesap.onayla': 'Hesap onaylandı',
  'hesap.askiya_al': 'Hesap askıya alındı',
  'hesap.askidan_cikar': 'Hesap askıdan çıkarıldı',
  'rol.degistir': 'Rol değiştirildi',
  'yetki.ver': 'Yetki verildi',
  'yetki.kaldir': 'Yetki kaldırıldı',
  'kategori.ekle': 'Kategori eklendi',
  'kategori.duzenle': 'Kategori düzenlendi',
  'urun_turu.ekle': 'Ürün türü eklendi',
  'urun_turu.duzenle': 'Ürün türü düzenlendi',
};

/// E29 süzgeci. Günler dahildir, boş bırakılan alan uygulanmaz.
typedef KayitSuzgeci = ({String? islem, DateTime? ilkGun, DateTime? sonGun});

const KayitSuzgeci bosKayitSuzgeci = (islem: null, ilkGun: null, sonGun: null);

/// Aynı günün kayıtları bir başlık altında toplanır, sıra değişmez.
List<({DateTime gun, List<IslemKaydi> kayitlar})> guneGore(
  List<IslemKaydi> kayitlar,
) {
  final gunler = <DateTime, List<IslemKaydi>>{};
  for (final kayit in kayitlar) {
    final DateTime(:year, :month, :day) = kayit.zaman;
    gunler.putIfAbsent(DateTime(year, month, day), () => []).add(kayit);
  }
  return [
    for (final MapEntry(key: gun, value: kayitlar) in gunler.entries)
      (gun: gun, kayitlar: kayitlar),
  ];
}
