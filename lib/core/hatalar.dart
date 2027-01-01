import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Ekranların tanıdığı dört hata türü (docs/03 "Hata yönetimi").
sealed class UygulamaHatasi implements Exception {
  const UygulamaHatasi(this.mesaj);

  /// Kullanıcıya gösterilen Türkçe cümle.
  final String mesaj;

  @override
  String toString() => mesaj;
}

/// Bir iş kuralı bozuldu. [kural] `G11` gibi kuralın numarasıdır, yoksa `null` olur.
final class KuralHatasi extends UygulamaHatasi {
  const KuralHatasi(super.mesaj, [this.kural]);

  final String? kural;
}

final class YetkiHatasi extends UygulamaHatasi {
  const YetkiHatasi() : super('Bu işlem için yetkiniz yok.');
}

final class BaglantiHatasi extends UygulamaHatasi {
  const BaglantiHatasi()
    : super('Bağlantı kurulamadı. İnternetinizi kontrol edip yeniden deneyin.');
}

final class BeklenmeyenHata extends UygulamaHatasi {
  const BeklenmeyenHata() : super('Bir sorun oluştu, yeniden deneyin.');
}

/// `Başlık 3 ile 150 karakter arasında olmalı.`
String uzunlukMesaji(String ad, int enAz, int enCok) =>
    '$ad $enAz ile $enCok karakter arasında olmalı.';

/// `Adres en çok 300 karakter olabilir.`
String enCokMesaji(String ad, int enCok) =>
    '$ad en çok $enCok karakter olabilir.';

/// Supabase'den gelen hatayı dört türden birine çevirir.
/// Veritabanının kendi mesajı hiçbir zaman olduğu gibi gösterilmez: İngilizcedir ve
/// reddedilen satırın değerlerini, örneğin fiyatı içerebilir (K5, K6).
UygulamaHatasi hatayaCevir(Object hata) => switch (hata) {
  UygulamaHatasi() => hata,
  // Bir sağlayıcı, hata veren başka bir sağlayıcıyı okuduysa asıl hata bunun içindedir.
  ProviderException(:final exception) => hatayaCevir(exception),
  PostgrestException() => _veritabaniHatasi(hata),
  // Sunucuya ulaşılamadıysa durum kodu yoktur. 500 ve üstü kodlar sunucunun kendi hatasıdır.
  AuthRetryableFetchException(statusCode: null) => const BaglantiHatasi(),
  AuthException(:final code) => _girisHatasi(code),
  TimeoutException() ||
  SocketException() ||
  TlsException() => const BaglantiHatasi(),
  // Açık bağlantı yanıt beklerken koparsa `http` paketinin kendi hatası gelir. Paket projeye
  // doğrudan eklenmediği için türüyle değil adıyla tanınır.
  _ when '$hata'.startsWith('ClientException') => const BaglantiHatasi(),
  _ => const BeklenmeyenHata(),
};

UygulamaHatasi _veritabaniHatasi(PostgrestException hata) =>
    switch (hata.code) {
      // Mesajı veritabanı fonksiyonlarımız yazar, Türkçedir.
      'P0001' => KuralHatasi(hata.message, hata.hint),
      '42501' => const YetkiHatasi(),
      '23503' || '23505' || '23514' => _kisitHatasi(hata.message),
      _ => const BeklenmeyenHata(),
    };

UygulamaHatasi _girisHatasi(String? kod) => switch (kod) {
  'invalid_credentials' => const KuralHatasi('E-posta veya şifre yanlış.'),
  'email_address_invalid' => const KuralHatasi('Geçerli bir e-posta yazın.'),
  'weak_password' => const KuralHatasi('Şifre en az 8 karakter olmalı.'),
  'same_password' => const KuralHatasi('Yeni şifre eskisinden farklı olmalı.'),
  'over_request_rate_limit' => const KuralHatasi(
    'Çok fazla deneme yapıldı. Biraz bekleyip yeniden deneyin.',
  ),
  _ => const BeklenmeyenHata(),
};

final _kisitAdi = RegExp('constraint "([^"]+)"');

KuralHatasi _kisitHatasi(String mesaj) =>
    _kisitlar[_kisitAdi.firstMatch(mesaj)?[1]] ??
    const KuralHatasi('Girilen bilgilerden biri uygun değil, kontrol edin.');

/// Kısıt adları supabase/migrations/0001_tablolar.sql dosyasındadır.
final _kisitlar = {
  'profil_ad_soyad_uzunlugu': KuralHatasi(uzunlukMesaji('Ad soyad', 2, 120)),
  'profil_telefon_bicimi': const KuralHatasi(
    'Telefon 10 ile 20 karakter arasında olmalı; rakam, boşluk ve + içerebilir.',
  ),
  'profil_eposta_benzersiz': const KuralHatasi('Bu e-posta ile bir hesap var.'),
  'profil_vergi_no_benzersiz': const KuralHatasi(
    'Bu vergi numarasıyla bir hesap var.',
  ),
  'profil_vergi_no_bicimi': const KuralHatasi(
    'Vergi numarası 10 rakam olmalı.',
  ),
  'profil_vergi_no_zorunlu': const KuralHatasi('Vergi numarası zorunlu.'),
  'profil_durum_notu_uzunlugu': KuralHatasi(
    uzunlukMesaji('Neden', 5, 300),
    'G20',
  ),
  'kurum_ad_uzunlugu': KuralHatasi(uzunlukMesaji('Kurum adı', 2, 120)),
  'kurum_adres_uzunlugu': KuralHatasi(enCokMesaji('Adres', 300)),
  'kurum_tanitim_uzunlugu': KuralHatasi(enCokMesaji('Tanıtım', 1000)),
  'firma_ad_uzunlugu': KuralHatasi(uzunlukMesaji('Firma adı', 2, 120)),
  'firma_tanitim_uzunlugu': KuralHatasi(enCokMesaji('Tanıtım', 1000)),
  'kategori_ad_uzunlugu': KuralHatasi(uzunlukMesaji('Kategori adı', 2, 40)),
  'kategori_ad_benzersiz': const KuralHatasi('Bu adda bir kategori zaten var.'),
  'kategori_renk_bicimi': const KuralHatasi('Listeden bir renk seçin.'),
  'urun_turu_ad_uzunlugu': KuralHatasi(uzunlukMesaji('Ürün türü adı', 2, 60)),
  'urun_turu_ad_benzersiz': const KuralHatasi(
    'Bu kategoride bu adda bir ürün türü zaten var.',
  ),
  'urun_turu_birim_gecerli': const KuralHatasi('Listeden bir birim seçin.'),
  'urun_ad_uzunlugu': KuralHatasi(uzunlukMesaji('Ürün adı', 2, 120)),
  'urun_aciklama_uzunlugu': KuralHatasi(uzunlukMesaji('Açıklama', 1, 500)),
  'teklif_urun_id_fkey': const KuralHatasi(
    'Bu ürünle verilmiş teklif var, silinemez.',
  ),
  'ihale_baslik_uzunlugu': KuralHatasi(uzunlukMesaji('Başlık', 3, 150), 'G1'),
  'ihale_aciklama_uzunlugu': KuralHatasi(
    uzunlukMesaji('Açıklama', 10, 2000),
    'G2',
  ),
  'ihale_tarih_sirasi': const KuralHatasi(
    'Son tarih yayın tarihinden önce olamaz.',
    'G5',
  ),
  'ihale_yil_araligi': const KuralHatasi(
    'Tarihlerin yılı 2000 ile 2100 arasında olmalı.',
    'G8',
  ),
  'ihale_miktar_siniri': const KuralHatasi(
    'Miktar 1 ile 1.000.000 arasında olmalı.',
    'G9',
  ),
  'ihale_urun_turu_kategoride': const KuralHatasi(
    'İstenen ürün, seçilen kategorinin ürünlerinden biri olmalı.',
    'G9',
  ),
  'ihale_iptal_nedeni_uzunlugu': KuralHatasi(
    uzunlukMesaji('İptal nedeni', 10, 500),
    'G19',
  ),
  'ihale_sarti_metin_uzunlugu': KuralHatasi(
    uzunlukMesaji('Her şart', 3, 300),
    'G23',
  ),
  'ihale_sorusu_soru_uzunlugu': KuralHatasi(
    uzunlukMesaji('Soru', 10, 500),
    'G24',
  ),
  'ihale_sorusu_yanit_uzunlugu': KuralHatasi(
    uzunlukMesaji('Yanıt', 1, 1000),
    'G24',
  ),
  'teklif_fiyat_siniri': const KuralHatasi(
    'Birim fiyat 0,01 ile 10.000.000 TL arasında olmalı.',
    'G12',
  ),
  'teklif_teslim_gunu_siniri': const KuralHatasi(
    'Teslim süresi 1 ile 365 gün arasında olmalı.',
  ),
  'teklif_firma_tek_teklif': const KuralHatasi(
    'Bu ihaleye daha önce teklif verdiniz.',
    'G13',
  ),
  'ihale_sonucu_gerekce_uzunlugu': KuralHatasi(
    uzunlukMesaji('Gerekçe', 10, 500),
    'G16',
  ),
};

/// Repository ve servis metotları Supabase isteğini bununla sarar.
/// Yalnızca `Exception` çevrilir. `TypeError` gibi programlama hataları olduğu gibi yükselir.
Future<T> hatayiCevirerek<T>(Future<T> Function() istek) async {
  try {
    return await istek();
  } on Exception catch (hata, iz) {
    Error.throwWithStackTrace(hatayaCevir(hata), iz);
  }
}
