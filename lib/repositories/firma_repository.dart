import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/bicim.dart';
import '../core/hatalar.dart';
import '../models/firma.dart';
import '../models/urun.dart';
import '../services/supabase_service.dart';
import 'katalog_repository.dart';
import 'urun_repository.dart';

final firmaRepositoryProvider = Provider<FirmaRepository>(
  (ref) => FirmaRepository(ref.watch(supabaseProvider)),
);

/// İletişim ve vergi bilgisi `profil` tablosundadır, buraya bilerek eklenmez.
const _temelSutunlar = 'id, ad, sehir_id, sehir(ad), tanitim';

/// Firmayı `Firma` modeline çeviren bütün sorgular bu sütunları okur.
const firmaSutunlari = '$_temelSutunlar, urun(kategori($kategoriSutunlari))';

class FirmaRepository {
  const FirmaRepository(this._supabase);

  final SupabaseClient _supabase;

  /// Ada göre sıralı. Kartların ihtiyacı olan her şey tek istekle gelir.
  ///
  /// Onaysız firmaları veritabanı gizler (G20). Yönetici onlara Kullanıcılar ekranında baktığı için
  /// satırı okuyabilir, bu listede o da görmez. Profil başkalarına boş gelir.
  Future<List<Firma>> firmalar() => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('firma')
        .select('$firmaSutunlari, profil(durum)');
    return [
      for (final satir in satirlar)
        if (satir case {'profil': null} || {'profil': {'durum': 'onayli'}})
          Firma.fromJson(satir),
    ]..sort((a, b) => turkceKarsilastir(a.ad, b.ad));
  });

  Future<FirmaDetayi> detay(String id) => hatayiCevirerek(() async {
    final satir = await _supabase
        .from('firma')
        .select('$_temelSutunlar, urun($urunSutunlari)')
        .eq('id', id)
        .maybeSingle();
    if (satir == null) throw const KuralHatasi('Bu firma bulunamadı.');
    return (
      firma: Firma.fromJson(satir),
      urunler: urunleriSirala([
        for (final urun in satir['urun'] as List<dynamic>)
          Urun.fromJson(urun as Map<String, dynamic>),
      ]),
    );
  });
}
