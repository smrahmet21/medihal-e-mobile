import 'dart:convert';
import 'dart:io';

import 'package:supabase/supabase.dart';

/// Örnek hesapları ve ihaleleri oluşturur. İçeriği docs/04-database-design.md "Örnek veri" bölümündedir.
///
/// Kullanım: dart run tool/ornek_veri.dart env/test.json
Future<void> main(List<String> girdiler) async {
  if (girdiler.length != 1 || !File(girdiler.single).existsSync()) {
    stderr.writeln('Kullanım: dart run tool/ornek_veri.dart env/test.json');
    exit(64);
  }

  final ayarlar = jsonDecode(
    File(girdiler.single).readAsStringSync(),
  ) as Map<String, dynamic>;
  String ayar(String ad) {
    final deger = ayarlar[ad];
    if (deger is String && deger.isNotEmpty) return deger;
    stderr.writeln('${girdiler.single} içinde $ad boş.');
    exit(78);
  }

  final sifre = ayar('ORNEK_SIFRE');
  final istemci = SupabaseClient(
    ayar('SUPABASE_URL'),
    ayar('SUPABASE_SECRET_KEY'),
    authOptions: const AuthClientOptions(
      autoRefreshToken: false,
      authFlowType: AuthFlowType.implicit,
    ),
  );

  try {
    final varOlanlar = await istemci
        .from('profil')
        .select('eposta')
        .like('eposta', '%$_alanAdi');
    if (varOlanlar.isNotEmpty) {
      stdout.writeln(
        'Örnek hesaplar zaten var (${varOlanlar.length} hesap). Hiçbir şey değiştirilmedi.',
      );
      return;
    }
    await _OrnekVeri(istemci, sifre).yukle();
  } finally {
    await istemci.dispose();
  }
}

const _alanAdi = '@ornek.test';

class _OrnekVeri {
  _OrnekVeri(this._istemci, this._sifre);

  final SupabaseClient _istemci;
  final String _sifre;

  // Sunucudaki ozel.bugun() API'ye açık değildir. Türkiye saati yıl boyunca UTC+3'tür.
  final DateTime _bugun = DateTime.now().toUtc().add(const Duration(hours: 3));

  late final Map<String, int> _kategoriler;
  late final Map<String, int> _urunTurleri;
  late final List<String> _kurumlar;
  late final List<String> _firmalar;
  final Map<(String firmaId, String kategori), String> _urunler = {};

  Future<void> yukle() async {
    _kategoriler = await _adlar('kategori');
    _urunTurleri = await _adlar('urun_turu');
    await _hesaplariEkle();

    // Geçmiş ihaleler ürünlerden önce eklenir, yoksa firmalara aylar önce kapanmış
    // ihaleler için "yeni ihale" bildirimi giderdi.
    final gecmis = [
      for (final ihale in _gecmisIhaleler)
        (ihale, await _ihaleEkle(ihale.taslak)),
    ];
    await _urunleriEkle();
    for (final (ihale, id) in gecmis) {
      await _teklifleriEkle(ihale, id);
    }
    for (final taslak in _guncelIhaleler) {
      await _ihaleEkle(taslak);
    }

    stdout.writeln(
      'Örnek veri yüklendi: 7 hesap, ${_urunler.length} ürün, '
      '${_gecmisIhaleler.length + _guncelIhaleler.length} ihale.',
    );
  }

  Future<Map<String, int>> _adlar(String tablo) async => {
    for (final satir in await _istemci.from(tablo).select('id, ad'))
      satir['ad'] as String: satir['id'] as int,
  };

  Future<void> _hesaplariEkle() async {
    final yonetici = await _hesapAc('yonetici', 'denetci', 'Deniz Aydın');
    // Kayıt tetikleyicisi yönetici kabul etmez (G21), rol sonradan değiştirilir.
    await _istemci
        .from('profil')
        .update({'rol_kodu': 'yonetici'})
        .eq('id', yonetici);
    await _hesapAc('denetci', 'denetci', 'Ece Kaya');

    _kurumlar = [
      await _kurulusAc('kurum1', 'kurum', 'Mert Demir', (
        ad: 'Örnek Devlet Hastanesi',
        vergiNo: '1000000001',
        sehirId: 6,
        tanitim: '400 yataklı örnek devlet hastanesi.',
      )),
      await _kurulusAc('kurum2', 'kurum', 'Selin Arslan', (
        ad: 'Deneme Şehir Hastanesi',
        vergiNo: '1000000002',
        sehirId: 34,
        tanitim: '900 yataklı örnek şehir hastanesi.',
      )),
    ];
    _firmalar = [
      await _kurulusAc('firma1', 'firma', 'Can Öztürk', (
        ad: 'Örnek Medikal',
        vergiNo: '2000000001',
        sehirId: 6,
        tanitim:
            'Ameliyathane ve cerrahi sarf ürünleri tedarik eden örnek firma.',
      )),
      await _kurulusAc('firma2', 'firma', 'Elif Şahin', (
        ad: 'Deneme Tıbbi Cihaz',
        vergiNo: '2000000002',
        sehirId: 35,
        tanitim: 'Hasta takip ve ölçüm cihazları satan örnek firma.',
      )),
      await _kurulusAc('firma3', 'firma', 'Burak Çelik', (
        ad: 'Numune Sağlık Ürünleri',
        vergiNo: '2000000003',
        sehirId: 16,
        tanitim: 'Hastanelere sarf malzemesi ve küçük cihaz satan örnek firma.',
      )),
    ];
  }

  /// Kurum veya firma hesabı açar, kurumun ya da firmanın kimliğini döndürür.
  Future<String> _kurulusAc(
    String kisaAd,
    String rol,
    String adSoyad,
    ({String ad, String vergiNo, int sehirId, String tanitim}) kurulus,
  ) async {
    final profilId = await _hesapAc(kisaAd, rol, adSoyad, {
      'kurulus_adi': kurulus.ad,
      'vergi_no': kurulus.vergiNo,
      'sehir_id': kurulus.sehirId,
    });
    final satir = await _istemci
        .from(rol)
        .update({'tanitim': kurulus.tanitim})
        .eq('profil_id', profilId)
        .select('id')
        .single();
    return satir['id'] as String;
  }

  Future<String> _hesapAc(
    String kisaAd,
    String rol,
    String adSoyad, [
    Map<String, dynamic> bilgi = const {},
  ]) async {
    final yanit = await _istemci.auth.admin.createUser(
      AdminUserAttributes(
        email: '$kisaAd$_alanAdi',
        password: _sifre,
        emailConfirm: true,
        userMetadata: {'rol': rol, 'ad_soyad': adSoyad, ...bilgi},
      ),
    );
    final id = yanit.user!.id;
    await _istemci.from('profil').update({'durum': 'onayli'}).eq('id', id);
    return id;
  }

  Future<void> _urunleriEkle() async {
    final satirlar = await _istemci
        .from('urun')
        .insert([
          for (final (firma, kategori, ad, aciklama) in _urunListesi)
            {
              'firma_id': _firmalar[firma],
              'kategori_id': _kategoriler[kategori],
              'ad': ad,
              'aciklama': aciklama,
            },
        ])
        .select('id, firma_id, kategori(ad)');
    for (final satir in satirlar) {
      final kategori = satir['kategori'] as Map<String, dynamic>;
      _urunler[(satir['firma_id'] as String, kategori['ad'] as String)] =
          satir['id'] as String;
    }
  }

  Future<String> _ihaleEkle(_Ihale ihale) async {
    final satir = await _istemci
        .from('ihale')
        .insert({
          'kurum_id': _kurumlar[ihale.kurum],
          'kategori_id': _kategoriler[ihale.kategori],
          'urun_turu_id': _urunTurleri[ihale.urun],
          'baslik': ihale.baslik,
          'aciklama': ihale.aciklama,
          'miktar': ihale.miktar,
          'yayin_tarihi': _gun(ihale.yayin),
          'son_tarih': _gun(ihale.son),
          'olusturuldu': _an(ihale.yayin < 0 ? ihale.yayin - 1 : 0)
              .toIso8601String(),
        })
        .select('id')
        .single();
    final id = satir['id'] as String;
    if (ihale.sartlar.isNotEmpty) {
      await _istemci.from('ihale_sarti').insert([
        for (final (sira, metin) in ihale.sartlar.indexed)
          {'ihale_id': id, 'sira': sira + 1, 'metin': metin},
      ]);
    }
    return id;
  }

  Future<void> _teklifleriEkle(_GecmisIhale ihale, String ihaleId) async {
    final taslak = ihale.taslak;
    final sartlar = await _istemci
        .from('ihale_sarti')
        .select('id')
        .eq('ihale_id', ihaleId)
        .order('sira', ascending: true);

    final enDusuk = ihale.fiyatlar.reduce((a, b) => a < b ? a : b);
    String? kazananId;
    for (final (firma, fiyatKurus) in ihale.fiyatlar.indexed) {
      final verildi = _an(taslak.son - 5 + firma).toIso8601String();
      final kazandi = ihale.gerekce != null && fiyatKurus == enDusuk;
      final teklif = await _istemci
          .from('teklif')
          .insert({
            'ihale_id': ihaleId,
            'firma_id': _firmalar[firma],
            'urun_id': _urunler[(_firmalar[firma], taslak.kategori)],
            'birim_fiyat_kurus': fiyatKurus,
            'teslim_gunu': 15 + 5 * firma,
            'sonuc': switch (ihale.gerekce) {
              null => 'bekliyor',
              _ => kazandi ? 'kazandi' : 'kaybetti',
            },
            'verildi': verildi,
            'guncellendi': verildi,
          })
          .select('id')
          .single();
      final teklifId = teklif['id'] as String;
      if (kazandi) kazananId = teklifId;
      if (sartlar.isNotEmpty) {
        await _istemci.from('teklif_sart_yaniti').insert([
          for (final (sira, sart) in sartlar.indexed)
            {
              'teklif_id': teklifId,
              'sart_id': sart['id'],
              // Karşılaştırma ekranında fark görünsün diye ikinci firma son şartı karşılamaz.
              'karsiliyor': !(firma == 1 && sira == sartlar.length - 1),
            },
        ]);
      }
    }

    if (ihale.gerekce case final gerekce?) {
      await _istemci.from('ihale_sonucu').insert({
        'ihale_id': ihaleId,
        'teklif_id': kazananId,
        'gerekce': gerekce,
        'secildi': _an(taslak.son + 2).toIso8601String(),
      });
    }
  }

  DateTime _an(int gunFarki) =>
      DateTime.now().toUtc().add(Duration(days: gunFarki));

  String _gun(int gunFarki) =>
      _bugun.add(Duration(days: gunFarki)).toIso8601String().substring(0, 10);
}

/// [yayin] ve [son], bugünden gün farkıdır.
typedef _Ihale = ({
  int kurum,
  String kategori,
  String urun,
  String baslik,
  String aciklama,
  int miktar,
  int yayin,
  int son,
  List<String> sartlar,
});

/// [fiyatlar] kuruştur, sırası firmaların sırasıdır. [gerekce] boşsa kazanan seçilmemiştir.
typedef _GecmisIhale = ({_Ihale taslak, List<int> fiyatlar, String? gerekce});

/// Firma sırası, kategori, ad, açıklama.
const _urunListesi = [
  (
    0,
    'Cerrahi Malzeme',
    'Pudrasız cerrahi eldiven',
    'Steril, 50 çiftlik kutu.',
  ),
  (0, 'Sarf Malzemesi', 'Üç katlı cerrahi maske', 'Lastikli, 50 adetlik kutu.'),
  (0, 'Tıbbi Cihaz', 'Masa tipi tansiyon aleti', 'Poliklinik kullanımı için.'),
  (1, 'Tıbbi Cihaz', 'Koldan tansiyon aleti', 'Dijital ekranlı, hafızalı.'),
  (
    1,
    'Cerrahi Malzeme',
    'Steril muayene eldiveni',
    'Tek kullanımlık, çift paketli.',
  ),
  (
    2,
    'Cerrahi Malzeme',
    'Lateks cerrahi eldiven',
    'Steril, farklı bedenlerde.',
  ),
  (2, 'Tıbbi Cihaz', 'Taşınabilir tansiyon aleti', 'Şarjlı, çantalı model.'),
];

const _enDusukTeklif = 'En düşük fiyatı veren ve şartları karşılayan teklif.';

const List<_GecmisIhale> _gecmisIhaleler = [
  (
    taslak: (
      kurum: 0,
      kategori: 'Cerrahi Malzeme',
      urun: 'Cerrahi eldiven',
      baslik: 'Ameliyathane Eldiven Alımı',
      aciklama: 'Ameliyathaneler için 3.000 çift cerrahi eldiven alınacaktır.',
      miktar: 3000,
      yayin: -170,
      son: -150,
      sartlar: [],
    ),
    fiyatlar: [4200, 4800, 5500],
    gerekce: _enDusukTeklif,
  ),
  (
    taslak: (
      kurum: 1,
      kategori: 'Cerrahi Malzeme',
      urun: 'Cerrahi eldiven',
      baslik: 'Yıllık Eldiven Alımı',
      aciklama: 'Bir yıllık 12.000 çift cerrahi eldiven ihtiyacı alınacaktır.',
      miktar: 12000,
      yayin: -65,
      son: -45,
      sartlar: [],
    ),
    fiyatlar: [5000, 4500, 6000],
    gerekce: _enDusukTeklif,
  ),
  (
    taslak: (
      kurum: 0,
      kategori: 'Tıbbi Cihaz',
      urun: 'Tansiyon aleti',
      baslik: 'Servisler İçin Tansiyon Aleti',
      aciklama: 'Yataklı servisler için 25 adet tansiyon aleti alınacaktır.',
      miktar: 25,
      yayin: -140,
      son: -120,
      sartlar: [],
    ),
    fiyatlar: [115000, 129000, 142000],
    gerekce: _enDusukTeklif,
  ),
  (
    taslak: (
      kurum: 1,
      kategori: 'Tıbbi Cihaz',
      urun: 'Tansiyon aleti',
      baslik: 'Acil Servis Tansiyon Aleti',
      aciklama: 'Acil servis için 40 adet tansiyon aleti alınacaktır.',
      miktar: 40,
      yayin: -80,
      son: -60,
      sartlar: [],
    ),
    fiyatlar: [135000, 120000, 160000],
    gerekce: _enDusukTeklif,
  ),
  (
    taslak: (
      kurum: 0,
      kategori: 'Tıbbi Cihaz',
      urun: 'Tansiyon aleti',
      baslik: 'Yoğun Bakım Tansiyon Aleti',
      aciklama: 'Yoğun bakım ünitesi için 20 adet tansiyon aleti alınacaktır.',
      miktar: 20,
      yayin: -30,
      son: -5,
      sartlar: [
        'Koldan ölçüm yapmalı.',
        'En az 60 ölçüm hafızası olmalı.',
        'En az 2 yıl garanti verilmeli.',
        'Teslimatta kullanıcı eğitimi verilmeli.',
      ],
    ),
    fiyatlar: [125000, 118000, 139000],
    gerekce: null,
  ),
];

const List<_Ihale> _guncelIhaleler = [
  (
    kurum: 1,
    kategori: 'Laboratuvar',
    urun: 'Biyokimya kiti',
    baslik: 'Biyokimya Kiti Alımı',
    aciklama: 'Merkez laboratuvarı için bir yıllık biyokimya kiti alınacaktır.',
    miktar: 1200,
    yayin: 7,
    son: 28,
    sartlar: ['Teslimde en az 12 ay kullanım süresi kalmış olmalı.'],
  ),
  (
    kurum: 1,
    kategori: 'Tıbbi Cihaz',
    urun: 'Tansiyon aleti',
    baslik: 'Tansiyon Aleti Alımı',
    aciklama: 'Poliklinikler için 60 adet dijital tansiyon aleti alınacaktır.',
    miktar: 60,
    yayin: -3,
    son: 12,
    sartlar: ['Koldan ölçmeli.', 'Dijital ekranlı olmalı.'],
  ),
  (
    kurum: 0,
    kategori: 'Cerrahi Malzeme',
    urun: 'Cerrahi eldiven',
    baslik: 'Cerrahi Eldiven Alımı',
    aciklama:
        'Ameliyathane için 5.000 çift steril cerrahi eldiven alınacaktır.',
    miktar: 5000,
    yayin: -1,
    son: 20,
    sartlar: ['Steril olmalı.', 'Pudrasız olmalı.'],
  ),
];
