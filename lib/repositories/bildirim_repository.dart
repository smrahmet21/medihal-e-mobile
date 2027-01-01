import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/hatalar.dart';
import '../models/bildirim.dart';
import '../services/bildirim_akisi_service.dart';
import '../services/supabase_service.dart';

final bildirimRepositoryProvider = Provider<BildirimRepository>(
  (ref) => BildirimRepository(
    ref.watch(supabaseProvider),
    ref.watch(bildirimAkisiServiceProvider),
  ),
);

/// Giriş yapan kullanıcının bildirimleri. Satırları veritabanı üretir, başkasınınkini satır kuralı gizler.
class BildirimRepository {
  const BildirimRepository(this._supabase, this._akis);

  static const sayfaBoyu = 30;

  final SupabaseClient _supabase;
  final BildirimAkisiService _akis;

  /// Yeniden eskiye.
  Future<List<Bildirim>> bildirimler({int atla = 0}) =>
      hatayiCevirerek(() async {
        final satirlar = await _supabase
            .from('bildirim')
            .select('id, ihale_id, tur, metin, okundu, olusturuldu')
            .order('olusturuldu', ascending: false)
            // Aynı anda oluşan iki bildirim sayfalar arasında atlanmasın diye sıra kesinleştirilir.
            .order('id', ascending: true)
            .range(atla, atla + sayfaBoyu - 1);
        return satirlar.map(Bildirim.fromJson).toList();
      });

  Future<int> okunmamisSayisi() => hatayiCevirerek(
    () => _supabase.from('bildirim').count().eq('okundu', false),
  );

  Future<void> okunduYap(String id) => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('bildirim')
        .update({'okundu': true})
        .eq('id', id)
        .select('id');
    if (satirlar.isEmpty) throw const YetkiHatasi();
  });

  /// Dönen satıra bakılmaz: başka cihazda okunduysa değişecek satır kalmamıştır, bu hata değildir.
  Future<void> hepsiniOkunduYap() => hatayiCevirerek(
    () =>
        _supabase.from('bildirim').update({'okundu': true}).eq('okundu', false),
  );

  Future<void> sil(String id) => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('bildirim')
        .delete()
        .eq('id', id)
        .select('id');
    if (satirlar.isEmpty) throw const YetkiHatasi();
  });

  /// Uygulama açıkken gelen bildirimler. Bağlantı her kurulduğunda `null` gelir, arada kaçan olabilir.
  Stream<Bildirim?> yeniler(String profilId) => _akis
      .eklenenler(tablo: 'bildirim', sutun: 'profil_id', deger: profilId)
      .map((satir) => satir == null ? null : Bildirim.fromJson(satir));
}
