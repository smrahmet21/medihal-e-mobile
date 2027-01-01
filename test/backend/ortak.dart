import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:supabase/supabase.dart';

import '../destek/dokuman.dart' as dokuman;

/// Backend testlerinin ortak yardımcıları. Testler yalnızca test projesine bağlanır:
/// env/uygulama.json içinde secret anahtar, env/yonetim.json içinde publishable anahtar
/// bulunmadığı için o dosyalarla çalıştırılınca [ortamiHazirla] testleri durdurur.
///
/// flutter test test/backend --dart-define-from-file=env/test.json --concurrency=1

const _url = String.fromEnvironment('SUPABASE_URL');
const _acikAnahtar = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const _gizliAnahtar = String.fromEnvironment('SUPABASE_SECRET_KEY');

/// tool/ornek_veri.dart ile açılan hesapların şifresi.
const ornekSifre = String.fromEnvironment('ORNEK_SIFRE');

/// tool/ornek_veri.dart ile oluşturulan hesaplar.
enum Hesap {
  yonetici,
  denetci,
  kurum1,
  kurum2,
  firma1,
  firma2,
  firma3;

  String get eposta => '$name@ornek.test';
}

final _istemciler = <SupabaseClient>[];
final _oturumlar = <Hesap, SupabaseClient>{};

/// Satır güvenliğini atlayan istemci. Yalnızca hazırlık, temizlik ve sonucu doğrulama içindir.
final SupabaseClient servis = _istemciKur(_gizliAnahtar);

/// Her test dosyasında main içinde ilk satırda çağrılır.
void ortamiHazirla() {
  setUpAll(() {
    if ([_url, _acikAnahtar, _gizliAnahtar, ornekSifre].any((d) => d.isEmpty)) {
      throw StateError(
        'Backend testleri --dart-define-from-file=env/test.json ile çalıştırılır.',
      );
    }
  });
  tearDownAll(() async {
    for (final istemci in _istemciler) {
      await istemci.dispose();
    }
  });
}

SupabaseClient _istemciKur(String anahtar) {
  final istemci = SupabaseClient(
    _url,
    anahtar,
    authOptions: const AuthClientOptions(
      autoRefreshToken: false,
      authFlowType: AuthFlowType.implicit,
    ),
  );
  _istemciler.add(istemci);
  return istemci;
}

/// Giriş yapmamış istemci.
SupabaseClient oturumsuz() => _istemciKur(_acikAnahtar);

/// Örnek hesapla giriş yapar. Giriş sayısı sınırlı olduğu için oturum dosya boyunca saklanır.
Future<SupabaseClient> giris(Hesap hesap) async {
  final acik = _oturumlar[hesap];
  if (acik != null) return acik;
  final istemci = oturumsuz();
  await istemci.auth.signInWithPassword(
    email: hesap.eposta,
    password: ornekSifre,
  );
  return _oturumlar[hesap] = istemci;
}

/// Türkiye saatine göre bugünden [fark] gün sonrası, `2027-01-31` biçiminde.
String gun(int fark) => DateTime.now()
    .toUtc()
    .add(Duration(hours: 3, days: fark))
    .toIso8601String()
    .substring(0, 10);

var _sayac = 0;
String _benzersiz() => '${DateTime.now().microsecondsSinceEpoch}${_sayac++}';

// Geçici hesap

typedef GeciciHesap = ({String id, String eposta, SupabaseClient istemci});

/// Kayıt formunun gönderdiği alanlar.
Map<String, dynamic> kayitBilgisi(String rol) {
  final no = _benzersiz();
  return {
    'rol': rol,
    'ad_soyad': 'Deneme Kişisi',
    if (rol != 'denetci') ...{
      'kurulus_adi': 'Deneme Kuruluşu $no',
      'vergi_no': no.substring(no.length - 10),
      'sehir_id': 34,
    },
  };
}

String geciciEposta() => 'gecici${_benzersiz()}@ornek.test';

/// Yeni hesap açar ve giriş yapar, test bitince hesabı siler.
Future<GeciciHesap> hesapAc(String rol, {String durum = 'beklemede'}) async {
  final eposta = geciciEposta();
  final yanit = await servis.auth.admin.createUser(
    AdminUserAttributes(
      email: eposta,
      password: ornekSifre,
      emailConfirm: true,
      userMetadata: kayitBilgisi(rol),
    ),
  );
  final id = yanit.user!.id;
  addTearDown(() => hesapSil(id));
  await durumYaz(id, durum);

  final istemci = oturumsuz();
  await istemci.auth.signInWithPassword(email: eposta, password: ornekSifre);
  return (id: id, eposta: eposta, istemci: istemci);
}

Future<void> durumYaz(String profilId, String durum) =>
    servis.from('profil').update({'durum': durum}).eq('id', profilId);

Future<void> hesapSil(String id) async {
  await servis.from('islem_kaydi').delete().eq('profil_id', id);
  await servis.from('kurum').delete().eq('profil_id', id);
  final firmalar = await servis.from('firma').select('id').eq('profil_id', id);
  for (final firma in firmalar) {
    await servis.from('urun').delete().eq('firma_id', firma['id'] as Object);
  }
  await servis.from('firma').delete().eq('profil_id', id);
  await servis.auth.admin.deleteUser(id);
}

// Deneme ihalesi

typedef DenemeIhalesi = ({String id, String baslik});

/// Benzersiz başlıklı ihale açar, test bitince ihaleyi, tekliflerini ve kayıtlarını siler.
Future<DenemeIhalesi> ihaleAc({
  Hesap kurum = Hesap.kurum1,
  String urun = 'Cerrahi eldiven',
  List<String> sartlar = const [],
  int yayin = 0,
  int son = 7,
}) async {
  final istemci = await giris(kurum);
  final tur = await istemci
      .from('urun_turu')
      .select('id, kategori_id')
      .eq('ad', urun)
      .single();
  final baslik = 'Deneme İhalesi ${_benzersiz()}';
  final id = await istemci.rpc<String>(
    'ihale_kaydet',
    params: {
      'p_id': null,
      'p_baslik': baslik,
      'p_aciklama': 'Backend testi için açılmış ihale.',
      'p_kategori_id': tur['kategori_id'],
      'p_urun_turu_id': tur['id'],
      'p_miktar': 100,
      'p_yayin_tarihi': gun(yayin),
      'p_son_tarih': gun(son),
      'p_sartlar': sartlar,
    },
  );
  addTearDown(() => ihaleTemizle(id, baslik));
  return (id: id, baslik: baslik);
}

/// İhaleyi; teklifleri, sonucu ve işlem kayıtlarıyla birlikte siler.
Future<void> ihaleTemizle(String id, String baslik) async {
  await servis.from('islem_kaydi').delete().eq('ihale_id', id);
  await servis.from('ihale_sonucu').delete().eq('ihale_id', id);
  await servis.from('teklif').delete().eq('ihale_id', id);
  await servis.from('ihale').delete().eq('id', id);
  // Silinen ihalenin kayıtlarında ihale kimliği boştur. Başlıkta joker karakter olabildiği için
  // karşılaştırma burada yapılır.
  final sonKayitlar = await servis
      .from('islem_kaydi')
      .select('id, aciklama')
      .isFilter('ihale_id', null)
      .like('islem', 'ihale.%')
      .order('zaman', ascending: false)
      .limit(20);
  await servis.from('islem_kaydi').delete().inFilter('id', [
    for (final kayit in sonKayitlar)
      if ((kayit['aciklama'] as String).startsWith('$baslik ihalesini '))
        kayit['id'] as String,
  ]);
}

/// İhaleyi dün kapanmış yapar.
Future<void> kapat(DenemeIhalesi ihale) => tarihYaz(ihale, -10, -1);

Future<void> tarihYaz(DenemeIhalesi ihale, int yayin, int son) => servis
    .from('ihale')
    .update({'yayin_tarihi': gun(yayin), 'son_tarih': gun(son)})
    .eq('id', ihale.id);

/// Firmanın ihalenin kategorisindeki ürünüyle teklif verir, teklifin kimliğini döndürür.
Future<String> teklifVer(
  Hesap firma,
  DenemeIhalesi ihale,
  int birimFiyatKurus,
) async {
  final istemci = await giris(firma);
  final hedef = await istemci
      .from('ihale')
      .select('kategori_id, ihale_sarti(id)')
      .eq('id', ihale.id)
      .single();
  final urun = await istemci
      .from('urun')
      .select('id, firma!inner(profil_id)')
      .eq('firma.profil_id', istemci.auth.currentUser!.id)
      .eq('kategori_id', hedef['kategori_id'] as int)
      .limit(1)
      .single();
  return istemci.rpc<String>(
    'teklif_ver',
    params: {
      'p_ihale_id': ihale.id,
      'p_urun_id': urun['id'],
      'p_birim_fiyat_kurus': birimFiyatKurus,
      'p_teslim_gunu': 10,
      'p_aciklama': '',
      'p_sart_yanitlari': [
        for (final sart in hedef['ihale_sarti'] as List<dynamic>)
          {
            'sart_id': (sart as Map<String, dynamic>)['id'],
            'karsiliyor': true,
            'aciklama': '',
          },
      ],
    },
  );
}

// Beklentiler

/// İsteğin veritabanında reddedildiğini doğrular. [kural] hint alanındaki numaradır.
Future<void> reddedilir(
  Future<Object?> istek,
  String kod, {
  String? kural,
  String? neden,
  String? mesaj,
}) async {
  var hata = isA<PostgrestException>().having((h) => h.code, 'code', kod);
  if (kural != null) hata = hata.having((h) => h.hint, 'hint', kural);
  if (mesaj != null) hata = hata.having((h) => h.message, 'message', mesaj);
  await expectLater(istek, throwsA(hata), reason: neden);
}

Future<void> yetkisiz(Future<Object?> istek, {String? neden, String? mesaj}) =>
    reddedilir(istek, '42501', neden: neden, mesaj: mesaj);

/// Uygulamanın çağırabildiği bütün fonksiyonların bu istemciyi yetki hatasıyla çevirdiğini doğrular.
/// [kapida] ise fonksiyon hiç çalışmamalıdır: içindeki kontrol ikinci kilittir, ona kalmamalı.
Future<void> hicbirFonksiyonuCagiramaz(
  SupabaseClient istemci, {
  bool kapida = false,
}) async {
  final fonksiyonlar = dokuman.fonksiyonlar();
  expect(fonksiyonlar.length, greaterThan(14));
  for (final MapEntry(key: ad, value: alanlar) in fonksiyonlar.entries) {
    await yetkisiz(
      istemci.rpc<Object?>(
        ad,
        params: {
          for (final MapEntry(key: alan, value: tur) in alanlar.entries)
            alan: switch (tur) {
              'uuid' => '00000000-0000-0000-0000-000000000000',
              'integer' || 'bigint' => 1,
              'boolean' => true,
              'date' => gun(0),
              'text' => 'Deneme metni',
              'jsonb' || 'text[]' => <String>[],
              _ => throw StateError('$ad: $tur türü için değer yok'),
            },
        },
      ),
      neden: ad,
      mesaj: kapida ? 'permission denied for function $ad' : null,
    );
  }
}

/// Repository'den gelen kural hatası. [kural] veritabanının bildirdiği numaradır.
Matcher kuralHatasi(String kural, [String? mesaj]) {
  final hata = isA<KuralHatasi>().having((h) => h.kural, 'kural', kural);
  return mesaj == null ? hata : hata.having((h) => h.mesaj, 'mesaj', mesaj);
}

final yetkiHatasi = isA<YetkiHatasi>();

// Kimlikler

/// Örnek hesabın kurumunun veya firmasının kimliği.
Future<String> kurulusId(Hesap hesap, String tablo) async {
  final satir = await servis
      .from(tablo)
      .select('id, profil!inner(eposta)')
      .eq('profil.eposta', hesap.eposta)
      .single();
  return satir['id'] as String;
}

Future<({int id, int kategoriId})> urunTuru(String ad) async {
  final satir = await servis
      .from('urun_turu')
      .select('id, kategori_id')
      .eq('ad', ad)
      .single();
  return (id: satir['id'] as int, kategoriId: satir['kategori_id'] as int);
}

/// Firmanın bu kategorideki ürünü.
Future<String> urunId(Hesap firma, String kategori) async {
  final satir = await servis
      .from('urun')
      .select('id, kategori!inner(ad)')
      .eq('firma_id', await kurulusId(firma, 'firma'))
      .eq('kategori.ad', kategori)
      .limit(1)
      .single();
  return satir['id'] as String;
}
