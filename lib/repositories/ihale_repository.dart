import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/bicim.dart';
import '../core/hatalar.dart';
import '../models/ihale.dart';
import '../models/ihale_durumu.dart';
import '../models/teklif_sonucu.dart';
import '../services/supabase_service.dart';

final ihaleRepositoryProvider = Provider<IhaleRepository>(
  (ref) => IhaleRepository(ref.watch(supabaseProvider)),
);

const _sutunlar =
    'id, kurum_id, kurum_adi, sehir_adi, kategori_id, kategori_adi, kategori_rengi, '
    'urun_turu_id, urun_adi, birim, gorsel, baslik, aciklama, miktar, yayin_tarihi, '
    'son_tarih, durum, kalan_gun, iptal_nedeni, takipte';

/// Sonuç satırını yalnızca teklifleri inceleyebilen hesap okur (G16).
const _sonuc = 'ihale_sonucu(ihale_id)';

class IhaleRepository {
  const IhaleRepository(this._supabase);

  static const sayfaBoyu = 20;

  /// Ana sayfada gösterilen ihale sayısı.
  static const kisaListeBoyu = 5;

  final SupabaseClient _supabase;

  /// Süzgece uyan ihalelerin [atla] kayıttan sonraki sayfası.
  Future<List<Ihale>> ara(IhaleSuzgeci suzgec, {int atla = 0}) =>
      hatayiCevirerek(() async {
        var sorgu = _supabase.from('ihale_ozeti').select(_sutunlar);
        if (suzgec.durum case final durum?) {
          sorgu = sorgu.eq('durum', durum.name);
        }
        if (suzgec.kategoriId case final id?) {
          sorgu = sorgu.eq('kategori_id', id);
        }
        if (suzgec.sehirId case final id?) sorgu = sorgu.eq('sehir_id', id);
        final kelime = turkceKucult(suzgec.kelime.trim());
        if (kelime.isNotEmpty) {
          sorgu = sorgu.like('arama_metni', '%${_kacir(kelime)}%'); // G7
        }
        // Kimlik de sıralanır, yoksa aynı tarihli ihaleler sayfalar arasında tekrar eder.
        final satirlar = await sorgu
            .order('son_tarih', ascending: suzgec.durum == IhaleDurumu.acik)
            .order('id', ascending: true)
            .range(atla, atla + sayfaBoyu - 1);
        return satirlar.map(Ihale.fromJson).toList();
      });

  Future<({SonucluIhale kayit, List<IhaleSarti> sartlar})> detay(String id) =>
      hatayiCevirerek(() async {
        final satir = await _supabase
            .from('ihale_ozeti')
            .select('$_sutunlar, $_sonuc, ihale_sarti(id, sira, metin)')
            .eq('id', id)
            .maybeSingle();
        if (satir == null) throw const KuralHatasi('Bu ihale artık yok.');
        return (
          kayit: _sonuclu(satir),
          sartlar: [
            for (final sart in satir['ihale_sarti'] as List<dynamic>)
              IhaleSarti.fromJson(sart as Map<String, dynamic>),
          ]..sort((a, b) => a.sira.compareTo(b.sira)),
        );
      });

  /// Kurumun bütün ihaleleri, sırasız.
  Future<List<SonucluIhale>> kurumunIhaleleri(String kurumId) =>
      hatayiCevirerek(() async {
        final satirlar = await _supabase
            .from('ihale_ozeti')
            .select('$_sutunlar, $_sonuc')
            .eq('kurum_id', kurumId);
        return satirlar.map(_sonuclu).toList();
      });

  /// Giriş yapan kullanıcının takip ettiği ihaleler, sırasız.
  Future<List<Ihale>> takipEdilenler() => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('ihale_ozeti')
        .select(_sutunlar)
        .eq('takipte', true);
    return satirlar.map(Ihale.fromJson).toList();
  });

  /// Son tarihi en yakın olandan başlar.
  Future<List<Ihale>> alandakiAciklar(Set<int> kategoriler) => _kisaListe(
    (ihaleler) => ihaleler
        .eq('durum', IhaleDurumu.acik.name)
        .inFilter('kategori_id', kategoriler.toList())
        .order('son_tarih', ascending: true),
  );

  Future<List<Ihale>> sonAcilanlar() =>
      _kisaListe((ihaleler) => ihaleler.order('olusturuldu', ascending: false));

  Future<List<Ihale>> sonKapananlar() => _kisaListe(
    (ihaleler) => ihaleler
        .eq('durum', IhaleDurumu.kapali.name)
        .order('son_tarih', ascending: false),
  );

  Future<List<Ihale>> _kisaListe(
    PostgrestTransformBuilder<PostgrestList> Function(
      PostgrestFilterBuilder<PostgrestList> ihaleler,
    )
    sec,
  ) => hatayiCevirerek(() async {
    final satirlar = await sec(_supabase.from('ihale_ozeti').select(_sutunlar))
        .order('id', ascending: true)
        .limit(kisaListeBoyu);
    return satirlar.map(Ihale.fromJson).toList();
  });

  Future<int> soruSayisi(String ihaleId) => hatayiCevirerek(() async {
    final sorular = await _supabase.rpc<List<dynamic>>(
      'ihale_sorulari',
      params: {'p_ihale_id': ihaleId},
    );
    return sorular.length;
  });

  /// Yalnızca ihaleyi açan kurum sorabilir (G14).
  Future<int> teklifSayisi(String ihaleId) => hatayiCevirerek(
    () => _supabase.rpc<int>('teklif_sayisi', params: {'p_ihale_id': ihaleId}),
  );

  /// Firmanın teklif verdiği ihalelerin kimlikleri ve kendi sonucu. [ihaleId] verilirse yalnızca o ihale.
  Future<Map<String, TeklifSonucu>> tekliflerininSonuclari(
    String firmaId, {
    String? ihaleId,
  }) => hatayiCevirerek(() async {
    var sorgu = _supabase
        .from('teklif_ozeti')
        .select('ihale_id, sonuc')
        .eq('firma_id', firmaId);
    if (ihaleId != null) sorgu = sorgu.eq('ihale_id', ihaleId);
    return {
      for (final satir in await sorgu)
        satir['ihale_id'] as String: TeklifSonucu.koddan(
          satir['sonuc'] as String,
        ),
    };
  });

  /// Kuralların tamamını veritabanı fonksiyonu kontrol eder, şartlar aynı işlemde yazılır.
  /// [id] verilmezse yeni ihale açar. İhalenin kimliğini döndürür.
  Future<String> kaydet(IhaleTaslagi taslak, {String? id}) => hatayiCevirerek(
    () => _supabase.rpc<String>(
      'ihale_kaydet',
      params: {
        'p_id': id,
        'p_baslik': taslak.baslik,
        'p_aciklama': taslak.aciklama,
        'p_kategori_id': taslak.kategoriId,
        'p_urun_turu_id': taslak.urunTuruId,
        'p_miktar': taslak.miktar,
        'p_yayin_tarihi': gunKodu(taslak.yayinTarihi),
        'p_son_tarih': gunKodu(taslak.sonTarih),
        'p_sartlar': taslak.sartlar,
      },
    ),
  );

  Future<void> iptalEt(String id, {required String neden}) => hatayiCevirerek(
    () => _supabase.rpc<void>(
      'ihale_iptal',
      params: {'p_ihale_id': id, 'p_neden': neden},
    ),
  );

  Future<void> sil(String id) => hatayiCevirerek(() async {
    final satirlar = await _supabase
        .from('ihale')
        .delete()
        .eq('id', id)
        .select('id');
    if (satirlar.isEmpty) throw const YetkiHatasi();
  });

  Future<void> takipEt(String ihaleId, {required String profilId}) =>
      hatayiCevirerek(
        // İhale başka cihazdan takibe alınmış olabilir, bu hata değildir.
        () => _supabase.from('favori_ihale').upsert({
          'profil_id': profilId,
          'ihale_id': ihaleId,
        }, ignoreDuplicates: true),
      );

  Future<void> takibiBirak(String ihaleId, {required String profilId}) =>
      hatayiCevirerek(() async {
        final satirlar = await _supabase
            .from('favori_ihale')
            .delete()
            .eq('profil_id', profilId)
            .eq('ihale_id', ihaleId)
            .select('ihale_id');
        if (satirlar.isEmpty) throw const YetkiHatasi();
      });
}

SonucluIhale _sonuclu(Map<String, dynamic> satir) =>
    (ihale: Ihale.fromJson(satir), sonucSecildi: satir['ihale_sonucu'] != null);

/// Kullanıcının yazdığı `%`, `_` ve `\` joker sayılmaz. `*` ise API'de kaçırılamayan bir jokerdir,
/// tek karakter tutan `_` ile değiştirilir.
String _kacir(String kelime) => kelime
    .replaceAllMapped(RegExp(r'[\\%_]'), (eslesme) => '\\${eslesme[0]}')
    .replaceAll('*', '_');
