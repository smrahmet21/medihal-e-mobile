import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/hatalar.dart';
import '../models/bildirim_tercihi.dart';
import '../models/firma.dart';
import '../models/kurum.dart';
import '../models/profil.dart';
import '../services/supabase_service.dart';
import 'firma_repository.dart';

final profilRepositoryProvider = Provider<ProfilRepository>(
  (ref) => ProfilRepository(ref.watch(supabaseProvider)),
);

const _profilSutunlari =
    'id, rol_kodu, ad_soyad, eposta, telefon, vergi_no, durum, durum_notu';

/// Oturumun başında gereken her şey.
typedef KendiBilgim = ({
  Profil profil,
  Set<String> yetkiler,

  /// Denetçide ve yöneticide boştur.
  String? kurulusId,
});

class ProfilRepository {
  const ProfilRepository(this._supabase);

  final SupabaseClient _supabase;

  /// Kullanıcının kendi profili, rolünün yetki kodları ve kuruluşunun kimliği.
  Future<KendiBilgim> kendim(String id) => hatayiCevirerek(() async {
    final satir = await _supabase
        .from('profil')
        .select(
          '$_profilSutunlari, rol(rol_yetki(yetki_kodu)), kurum(id), firma(id)',
        )
        .eq('id', id)
        .single();
    final rol = satir['rol'] as Map<String, dynamic>;
    final kurulus = (satir['kurum'] ?? satir['firma']) as Map<String, dynamic>?;
    return (
      profil: Profil.fromJson(satir),
      yetkiler: {
        for (final yetki in rol['rol_yetki'] as List<dynamic>)
          (yetki as Map<String, dynamic>)['yetki_kodu'] as String,
      },
      kurulusId: kurulus?['id'] as String?,
    );
  });

  Future<ProfilAyrintisi> ayrintilar(String id) => hatayiCevirerek(() async {
    final satir = await _supabase
        .from('profil')
        .select(
          '$_profilSutunlari, '
          'kurum(id, ad, sehir_id, sehir(ad), adres, tanitim), '
          'firma($firmaSutunlari)',
        )
        .eq('id', id)
        .single();
    final kurum = satir['kurum'] as Map<String, dynamic>?;
    final firma = satir['firma'] as Map<String, dynamic>?;
    return (
      profil: Profil.fromJson(satir),
      kurum: kurum == null ? null : Kurum.fromJson(kurum),
      firma: firma == null ? null : Firma.fromJson(firma),
    );
  });

  // Yalnızca değişmesine izin verilen sütunlar gönderilir. Kuruluş adı, vergi numarası, e-posta
  // ve rol gönderilseydi veritabanı bütün isteği reddederdi (G21).

  Future<void> profilKaydet(
    String id, {
    required String adSoyad,
    required String? telefon,
  }) => _guncelle('profil', id, {'ad_soyad': adSoyad, 'telefon': telefon});

  Future<void> kurumKaydet(
    String id, {
    required int sehirId,
    required String adres,
    required String tanitim,
  }) => _guncelle('kurum', id, {
    'sehir_id': sehirId,
    'adres': adres,
    'tanitim': tanitim,
  });

  Future<void> firmaKaydet(
    String id, {
    required int sehirId,
    required String tanitim,
  }) => _guncelle('firma', id, {'sehir_id': sehirId, 'tanitim': tanitim});

  Future<BildirimTercihi> tercih(String id) => hatayiCevirerek(() async {
    final satir = await _supabase
        .from('bildirim_tercihi')
        .select('yeni_ihale, sonuc, soru')
        .eq('profil_id', id)
        .single();
    return BildirimTercihi.fromJson(satir);
  });

  Future<void> tercihKaydet(String id, TercihTuru tur, {required bool acik}) =>
      _guncelle('bildirim_tercihi', id, {
        switch (tur) {
          TercihTuru.yeniIhale => 'yeni_ihale',
          TercihTuru.sonuc => 'sonuc',
          TercihTuru.soru => 'soru',
        }: acik,
      }, anahtar: 'profil_id');

  Future<void> _guncelle(
    String tablo,
    String id,
    Map<String, Object?> degerler, {
    String anahtar = 'id',
  }) => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from(tablo)
        .update(degerler)
        .eq(anahtar, id)
        .select(anahtar);
    if (satirlar.isEmpty) throw const YetkiHatasi();
  });
}
