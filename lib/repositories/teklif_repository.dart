import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/hatalar.dart';
import '../models/teklif.dart';
import '../models/teklif_araligi.dart';
import '../services/supabase_service.dart';

final teklifRepositoryProvider = Provider<TeklifRepository>(
  (ref) => TeklifRepository(ref.watch(supabaseProvider)),
);

const _sutunlar =
    'id, ihale_id, ihale_basligi, ihale_durumu, son_tarih, kurum_adi, firma_id, firma_adi, '
    'urun_id, urun_adi, birim_fiyat_kurus, miktar, birim, toplam_kurus, teslim_gunu, aciklama, '
    'sonuc, verildi, guncellendi';

const _detaySutunlari =
    '$_sutunlar, teklif_sart_yaniti(karsiliyor, aciklama, ihale_sarti(id, sira, metin))';

/// Kimin hangi teklifi göreceğini veritabanındaki satır kuralı belirler (G14, G15, G25).
/// Buradaki koşullar yalnızca hangi listenin istendiğini söyler, gizlilik sağlamaz.
class TeklifRepository {
  const TeklifRepository(this._supabase);

  final SupabaseClient _supabase;

  /// Son tarihi en yeni olandan başlar.
  Future<List<Teklif>> firmaninTeklifleri(String firmaId) =>
      hatayiCevirerek(() async {
        final satirlar = await _supabase
            .from('teklif_ozeti')
            .select(_sutunlar)
            .eq('firma_id', firmaId)
            .order('son_tarih', ascending: false)
            .order('id', ascending: true);
        return satirlar.map(Teklif.fromJson).toList();
      });

  /// Karşılanan şart sayısı da aynı istekle gelir.
  Future<List<GelenTeklif>> ihaleninTeklifleri(String ihaleId) =>
      hatayiCevirerek(() async {
        final satirlar = await _supabase
            .from('teklif_ozeti')
            .select('$_sutunlar, teklif_sart_yaniti(karsiliyor)')
            .eq('ihale_id', ihaleId);
        return satirlar.map(_gelen).toList();
      });

  Future<TeklifDetayi> detay(String id) => hatayiCevirerek(() async {
    final satir = await _supabase
        .from('teklif_ozeti')
        .select(_detaySutunlari)
        .eq('id', id)
        .maybeSingle();
    // "Yetkiniz yok" denseydi bu teklifin var olduğu anlaşılırdı (G14).
    if (satir == null) throw const KuralHatasi('Teklif bulunamadı.');
    return _detay(satir);
  });

  /// Firmanın bu ihaledeki teklifi, vermediyse `null`.
  Future<TeklifDetayi?> firmaninTeklifi(
    String ihaleId, {
    required String firmaId,
  }) => hatayiCevirerek(() async {
    final satir = await _supabase
        .from('teklif_ozeti')
        .select(_detaySutunlari)
        .eq('ihale_id', ihaleId)
        .eq('firma_id', firmaId)
        .maybeSingle();
    return satir == null ? null : _detay(satir);
  });

  /// Teklif yoksa ekler, varsa yerine geçer (G13). Kuralları veritabanı fonksiyonu kontrol eder.
  Future<void> ver(String ihaleId, TeklifTaslagi taslak) => hatayiCevirerek(
    () => _supabase.rpc<void>(
      'teklif_ver',
      params: {
        'p_ihale_id': ihaleId,
        'p_urun_id': taslak.urunId,
        'p_birim_fiyat_kurus': taslak.birimFiyatKurus,
        'p_teslim_gunu': taslak.teslimGunu,
        'p_aciklama': taslak.aciklama,
        'p_sart_yanitlari': [
          for (final yanit in taslak.yanitlar)
            {
              'sart_id': yanit.sartId,
              'karsiliyor': yanit.karsiliyor,
              'aciklama': yanit.aciklama,
            },
        ],
      },
    ),
  );

  /// Oturumdaki firmanın teklifini siler.
  Future<void> geriCek(String ihaleId) => hatayiCevirerek(
    () =>
        _supabase.rpc<void>('teklif_geri_cek', params: {'p_ihale_id': ihaleId}),
  );

  /// Yeterli geçmiş teklif yoksa `null` (G17).
  Future<TeklifAraligi?> aralik(String ihaleId) => hatayiCevirerek(() async {
    final satirlar = await _supabase.rpc<List<dynamic>>(
      'teklif_araligi',
      params: {'p_ihale_id': ihaleId},
    );
    return satirlar.isEmpty
        ? null
        : TeklifAraligi.fromJson(satirlar.single as Map<String, dynamic>);
  });

  Future<void> kazananSec(
    String ihaleId, {
    required String teklifId,
    required String gerekce,
  }) => hatayiCevirerek(
    () => _supabase.rpc<void>(
      'kazanan_sec',
      params: {
        'p_ihale_id': ihaleId,
        'p_teklif_id': teklifId,
        'p_gerekce': gerekce,
      },
    ),
  );

  /// Kazanan seçilmediyse `null`.
  Future<IhaleSonucu?> ihaleSonucu(String ihaleId) => hatayiCevirerek(() async {
    final satir = await _supabase
        .from('ihale_sonucu')
        .select('ihale_id, teklif_id, gerekce, secildi')
        .eq('ihale_id', ihaleId)
        .maybeSingle();
    return satir == null ? null : IhaleSonucu.fromJson(satir);
  });
}

GelenTeklif _gelen(Map<String, dynamic> satir) {
  final yanitlar = satir['teklif_sart_yaniti'] as List<dynamic>;
  return GelenTeklif(
    Teklif.fromJson(satir),
    sartSayisi: yanitlar.length,
    karsilanan: yanitlar
        .where((yanit) => (yanit as Map<String, dynamic>)['karsiliyor'] == true)
        .length,
  );
}

TeklifDetayi _detay(Map<String, dynamic> satir) => (
  teklif: Teklif.fromJson(satir),
  yanitlar: [
    for (final yanit in satir['teklif_sart_yaniti'] as List<dynamic>)
      SartYaniti.fromJson(yanit as Map<String, dynamic>),
  ]..sort((a, b) => a.sira.compareTo(b.sira)),
);
