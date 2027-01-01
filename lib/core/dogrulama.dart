import 'bicim.dart';
import 'hatalar.dart';

/// Form alanlarının kontrolleri. Değer uygunsa `null`, değilse alanın altında yazacak mesajı döndürür.
/// Sınırlar veritabanındaki kısıtlarla aynıdır (docs/04), asıl kontrolü veritabanı yapar (K2).
abstract final class Dogrulama {
  static String? baslik(String? deger) =>
      _uzunluk('Başlık', deger, 3, 150); // G1

  static String? aciklama(String? deger) =>
      _uzunluk('Açıklama', deger, 10, 2000); // G2

  static String? miktar(String? deger) {
    final metin = _kirp(deger);
    if (metin.isEmpty) return 'Miktarı yazın.';
    if (!_rakamlar.hasMatch(metin)) {
      return 'Miktarı yalnızca rakamla yazın, örneğin 5000.';
    }
    return _aralikta(metin, 1, 1000000)
        ? null
        : 'Miktar 1 ile 1.000.000 arasında olmalı.'; // G9
  }

  /// İki tarihi birlikte kontrol eder. Bugünün tarihi sunucudan geldiği için G18 burada değildir.
  static String? tarihler(DateTime? yayin, DateTime? son) {
    if (yayin == null || son == null) {
      return 'Yayın tarihini ve son tarihi seçin.'; // G4
    }
    bool yilUygun(DateTime tarih) => tarih.year >= 2000 && tarih.year <= 2100;
    if (!yilUygun(yayin) || !yilUygun(son)) {
      return 'Tarihlerin yılı 2000 ile 2100 arasında olmalı.'; // G8
    }
    if (_gun(son).isBefore(_gun(yayin))) {
      return 'Son tarih yayın tarihinden önce olamaz.'; // G5
    }
    return null;
  }

  static String? birimFiyat(String? deger) {
    final metin = _kirp(deger);
    if (metin.isEmpty) return 'Birim fiyatı yazın.';
    final int kurus;
    try {
      kurus = paraOku(metin);
    } on KuralHatasi catch (hata) {
      return hata.mesaj;
    }
    return kurus >= 1 && kurus <= 1000000000
        ? null
        : 'Birim fiyat 0,01 ile 10.000.000 TL arasında olmalı.'; // G12
  }

  static String? teslimGunu(String? deger) {
    final metin = _kirp(deger);
    if (metin.isEmpty) return 'Teslim süresini yazın.';
    return _rakamlar.hasMatch(metin) && _aralikta(metin, 1, 365)
        ? null
        : 'Teslim süresi 1 ile 365 gün arasında olmalı.';
  }

  /// Teklifin açıklaması, boş bırakılabilir.
  static String? teklifAciklamasi(String? deger) =>
      _enCok('Açıklama', deger, 1000);

  /// Şart yanıtının açıklaması, boş bırakılabilir (G23).
  static String? sartAciklamasi(String? deger) =>
      _enCok('Şart açıklaması', deger, 300);

  static String? kategoriAdi(String? deger) =>
      _uzunluk('Kategori adı', deger, 2, 40);

  static String? urunTuruAdi(String? deger) =>
      _uzunluk('Ürün türü adı', deger, 2, 60);

  static String? urunAdi(String? deger) => _uzunluk('Ürün adı', deger, 2, 120);

  static String? urunAciklamasi(String? deger) =>
      _uzunluk('Açıklama', deger, 1, 500);

  static String? adSoyad(String? deger) => _uzunluk('Ad soyad', deger, 2, 120);

  static String? kurumAdi(String? deger) =>
      _uzunluk('Kurum adı', deger, 2, 120);

  static String? firmaAdi(String? deger) =>
      _uzunluk('Firma adı', deger, 2, 120);

  static String? eposta(String? deger) => _eposta.hasMatch(_kirp(deger))
      ? null
      : 'Geçerli bir e-posta yazın, örneğin ad@kurum.com.';

  /// Şifrenin başındaki ve sonundaki boşluk şifreye dahildir, silinmez.
  static String? sifre(String? deger) =>
      (deger ?? '').runes.length >= 8 ? null : 'Şifre en az 8 karakter olmalı.';

  static String? vergiNo(String? deger) => _vergiNo.hasMatch(_kirp(deger))
      ? null
      : 'Vergi numarası 10 rakam olmalı.';

  /// Telefon boş bırakılabilir.
  static String? telefon(String? deger) {
    final metin = _kirp(deger);
    return metin.isEmpty || _telefon.hasMatch(metin)
        ? null
        : 'Telefon 10 ile 20 karakter arasında olmalı; rakam, boşluk ve + içerebilir.';
  }

  /// İhalenin bir şartı (G23).
  static String? sart(String? deger) => _uzunluk('Her şart', deger, 3, 300);

  static String? soru(String? deger) => _uzunluk('Soru', deger, 10, 500);

  static String? yanit(String? deger) => _uzunluk('Yanıt', deger, 1, 1000);

  /// Kazanan seçiminin gerekçesi (G16).
  static String? gerekce(String? deger) => _uzunluk('Gerekçe', deger, 10, 500);

  /// İhaleyi iptal etme nedeni (G19).
  static String? iptalNedeni(String? deger) =>
      _uzunluk('İptal nedeni', deger, 10, 500);

  /// Kurumun adresi, boş bırakılabilir.
  static String? adres(String? deger) => _enCok('Adres', deger, 300);

  /// Kurumun ve firmanın tanıtımı, boş bırakılabilir.
  static String? tanitim(String? deger) => _enCok('Tanıtım', deger, 1000);

  /// Hesabı reddetme veya askıya alma nedeni (G20).
  static String? askiNedeni(String? deger) => _uzunluk('Neden', deger, 5, 300);

  static final _rakamlar = RegExp(r'^\d+$');
  static final _eposta = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _vergiNo = RegExp(r'^\d{10}$');
  static final _telefon = RegExp(r'^[0-9+ ]{10,20}$');

  static String _kirp(String? deger) => (deger ?? '').trim();

  static DateTime _gun(DateTime tarih) =>
      DateTime(tarih.year, tarih.month, tarih.day);

  static bool _aralikta(String rakamlar, int enAz, int enCok) {
    final sayi = int.tryParse(rakamlar);
    return sayi != null && sayi >= enAz && sayi <= enCok;
  }

  static String? _enCok(String ad, String? deger, int enCok) =>
      _kirp(deger).runes.length <= enCok ? null : enCokMesaji(ad, enCok);

  static String? _uzunluk(String ad, String? deger, int enAz, int enCok) {
    // Veritabanı harfleri sayar. String.length ise emojiyi iki karakter sayar.
    final uzunluk = _kirp(deger).runes.length;
    return uzunluk >= enAz && uzunluk <= enCok
        ? null
        : uzunlukMesaji(ad, enAz, enCok);
  }
}
