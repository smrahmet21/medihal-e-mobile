import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/hatalar.dart';
import '../models/hesap_durumu.dart';
import '../models/kullanici.dart';
import '../services/supabase_service.dart';

final kullaniciRepositoryProvider = Provider<KullaniciRepository>(
  (ref) => KullaniciRepository(ref.watch(supabaseProvider)),
);

const _sutunlar =
    'id, rol_kodu, ad_soyad, eposta, telefon, vergi_no, durum, durum_notu, olusturuldu, '
    'kurum(ad, sehir(ad)), firma(ad, sehir(ad))';

/// Yöneticinin diğer hesaplarla ilgili işlemleri. Diğer roller yalnızca kendi satırını okur.
class KullaniciRepository {
  const KullaniciRepository(this._supabase);

  static const sayfaBoyu = 30;

  final SupabaseClient _supabase;

  /// Onay bekleyenler eskiden yeniye, diğerleri ada göre gelir.
  Future<List<Kullanici>> kullanicilar(HesapDurumu durum, {int atla = 0}) =>
      hatayiCevirerek(() async {
        final satirlar = await _supabase
            .from('profil')
            .select(_sutunlar)
            .eq('durum', durum.name)
            .order(
              durum == HesapDurumu.beklemede ? 'olusturuldu' : 'ad_soyad',
              ascending: true,
            )
            // Aynı adlı iki hesap sayfalar arasında atlanmasın diye sıra kesinleştirilir.
            .order('id', ascending: true)
            .range(atla, atla + sayfaBoyu - 1);
        return satirlar.map(Kullanici.fromJson).toList();
      });

  Future<int> sayisi(HesapDurumu durum) => hatayiCevirerek(
    () => _supabase.from('profil').count().eq('durum', durum.name),
  );

  Future<Kullanici> kullanici(String id) => hatayiCevirerek(() async {
    final satir = await _supabase
        .from('profil')
        .select(_sutunlar)
        .eq('id', id)
        .maybeSingle();
    if (satir == null) throw const KuralHatasi('Bu hesap bulunamadı.');
    return Kullanici.fromJson(satir);
  });

  /// Onaylar, askıya alır veya askıdan çıkarır. Askıya alırken [neden] zorunludur (G20).
  Future<void> durumDegistir(String id, HesapDurumu durum, {String? neden}) =>
      hatayiCevirerek(
        () => _supabase.rpc<void>(
          'hesap_durumu_degistir',
          params: {'p_profil_id': id, 'p_durum': durum.name, 'p_not': neden},
        ),
      );
}
