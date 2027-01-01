import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/bicim.dart';
import '../core/hatalar.dart';
import '../models/kategori.dart';
import '../models/sehir.dart';
import '../models/urun_turu.dart';
import '../services/supabase_service.dart';

final katalogRepositoryProvider = Provider<KatalogRepository>(
  (ref) => KatalogRepository(ref.watch(supabaseProvider)),
);

/// Kategoriyi ilişkisiyle birlikte okuyan sorgular da bu sütunları kullanır.
const kategoriSutunlari = 'id, ad, renk, gorsel, aktif';

/// Listeler Türk alfabesine göre sıralı gelir. Yazma yöneticinindir, silme yoktur (docs/06).
class KatalogRepository {
  const KatalogRepository(this._supabase);

  final SupabaseClient _supabase;

  /// Giriş yapmadan okunabilen tek tablo, kayıt formu kullanır.
  Future<List<Sehir>> sehirler() => hatayiCevirerek(() async {
    final satirlar = await _supabase.from('sehir').select('id, ad');
    return satirlar.map(Sehir.fromJson).toList()
      ..sort((a, b) => turkceKarsilastir(a.ad, b.ad));
  });

  /// Pasif kategoriler de gelir, eski kayıtların kategorisi olabilirler.
  Future<List<Kategori>> kategoriler() => hatayiCevirerek(() async {
    final satirlar = await _supabase.from('kategori').select(kategoriSutunlari);
    return satirlar.map(Kategori.fromJson).toList()
      ..sort((a, b) => turkceKarsilastir(a.ad, b.ad));
  });

  Future<List<UrunTuru>> urunTurleri() => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('urun_turu')
        .select('id, kategori_id, ad, birim, gorsel, aktif');
    return satirlar.map(UrunTuru.fromJson).toList()
      ..sort((a, b) => turkceKarsilastir(a.ad, b.ad));
  });

  /// [id] verilmezse yeni kategori ekler.
  Future<void> kategoriKaydet({
    int? id,
    required String ad,
    required String renk,
  }) => _yaz('kategori', id, {'ad': ad, 'renk': renk});

  Future<void> kategoriAktifligi(int id, {required bool aktif}) =>
      _yaz('kategori', id, {'aktif': aktif});

  /// [id] verilmezse yeni ürün türü ekler.
  Future<void> urunTuruKaydet({
    int? id,
    required int kategoriId,
    required String ad,
    required String birim,
  }) => _yaz('urun_turu', id, {
    'kategori_id': kategoriId,
    'ad': ad,
    'birim': birim,
  });

  Future<void> urunTuruAktifligi(int id, {required bool aktif}) =>
      _yaz('urun_turu', id, {'aktif': aktif});

  Future<void> _yaz(String tablo, int? id, Map<String, Object> degerler) =>
      hatayiCevirerek(() async {
        final satirlar = await (id == null
            ? _supabase.from(tablo).insert(degerler).select('id')
            : _supabase.from(tablo).update(degerler).eq('id', id).select('id'));
        if (satirlar.isEmpty) throw const YetkiHatasi();
      });
}
