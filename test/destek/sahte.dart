import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/bildirim_tercihi.dart';
import 'package:medihale_mobil/models/firma.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/kategori.dart';
import 'package:medihale_mobil/models/kurum.dart';
import 'package:medihale_mobil/models/profil.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/sehir.dart';
import 'package:medihale_mobil/models/urun.dart';
import 'package:medihale_mobil/models/urun_turu.dart';
import 'package:medihale_mobil/repositories/firma_repository.dart';
import 'package:medihale_mobil/repositories/katalog_repository.dart';
import 'package:medihale_mobil/repositories/profil_repository.dart';
import 'package:medihale_mobil/repositories/urun_repository.dart';
import 'package:medihale_mobil/services/auth_service.dart';
import 'package:medihale_mobil/uygulama.dart';

import 'dokuman.dart';
import 'ekran.dart';

/// Widget testlerinde Supabase'in yerine geçen parçalar.
class Sahte {
  final auth = SahteAuthService();
  final profil = SahteProfilRepository();
  final katalog = SahteKatalogRepository();
  final urun = SahteUrunRepository();
  final firma = SahteFirmaRepository();

  List<Override> get overrides => [
    authServiceProvider.overrideWithValue(auth),
    profilRepositoryProvider.overrideWithValue(profil),
    katalogRepositoryProvider.overrideWithValue(katalog),
    urunRepositoryProvider.overrideWithValue(urun),
    firmaRepositoryProvider.overrideWithValue(firma),
  ];

  /// Uygulamanın tamamını sahte parçalarla açar.
  Future<void> ac(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (sayi, hata) => null,
        overrides: overrides,
        child: const Uygulama(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Ayarlar ekranındayken onaylayarak çıkar.
  Future<void> cikisYap(WidgetTester tester) async {
    await tester.bas(find.widgetWithText(OutlinedButton, 'Çıkış yap'));
    await tester.bas(find.widgetWithText(FilledButton, 'Çıkış yap'));
  }

  /// Sonraki girişte veya açılışta bu hesap bulunur.
  void hesap(
    Rol rol, {
    HesapDurumu durum = HesapDurumu.onayli,
    String? not,
    Set<String>? yetkiler,
    String? kurulusId,
  }) {
    profil
      ..durum = durum
      ..rol = rol
      ..not = not
      ..yetkiler = yetkiler ?? rolYetkileri()[rol]!
      ..kurulusId =
          kurulusId ??
          switch (rol) {
            Rol.kurum => 'kurum-1',
            Rol.firma => 'firma-1',
            _ => null,
          };
  }
}

class SahteAuthService implements AuthService {
  final _degisim = StreamController<void>.broadcast();

  @override
  String? kullaniciId;

  /// Dolu ise sonraki istek bu hatayla biter.
  Object? hata;

  /// Dolu ise istek bu tamamlanana kadar bekler.
  Completer<void>? bekleyen;

  final girisler = <({String eposta, String sifre})>[];
  final kayitlar = <({Rol rol, String adSoyad, KurulusBilgisi? kurulus})>[];

  @override
  Stream<void> get oturumDegisimi => _degisim.stream;

  /// Oturumu sunucunun kapatması gibi, uygulamanın başlatmadığı değişiklik.
  void disaridanKapat() {
    kullaniciId = null;
    _degisim.add(null);
  }

  Future<void> _istek() async {
    await bekleyen?.future;
    if (hata case final hata?) {
      this.hata = null;
      throw hata;
    }
  }

  @override
  Future<void> girisYap({required String eposta, required String sifre}) async {
    girisler.add((eposta: eposta, sifre: sifre));
    await _istek();
    kullaniciId = eposta;
  }

  @override
  Future<void> kayitOl({
    required Rol rol,
    required String adSoyad,
    required String eposta,
    required String sifre,
    KurulusBilgisi? kurulus,
  }) async {
    kayitlar.add((rol: rol, adSoyad: adSoyad, kurulus: kurulus));
    await _istek();
    kullaniciId = eposta;
  }

  final sifreler = <({String simdiki, String yeni})>[];

  @override
  Future<void> sifreDegistir({
    required String simdiki,
    required String yeni,
  }) async {
    sifreler.add((simdiki: simdiki, yeni: yeni));
    // Gerçeğinde yeniden giriş yapıldığı için oturum değişikliği olayı gelir.
    _degisim.add(null);
    await _istek();
  }

  @override
  Future<void> cikisYap() async => kullaniciId = null;
}

class SahteProfilRepository implements ProfilRepository {
  HesapDurumu durum = HesapDurumu.onayli;
  Rol rol = Rol.kurum;
  String? not;
  Set<String> yetkiler = const {};
  String? kurulusId;
  Object? hata;
  int okunma = 0;

  String adSoyad = 'Deneme Kişisi';
  String? telefon;
  Sehir sehir = const Sehir(id: 34, ad: 'İstanbul');
  String adres = '';
  String tanitim = '';
  BildirimTercihi tercihler = const BildirimTercihi(
    yeniIhale: true,
    sonuc: true,
    soru: true,
  );

  /// Dolu ise profil, kuruluş veya tercih kaydı bu hatayla biter.
  Object? profilHatasi;
  Object? kurulusHatasi;
  Object? tercihHatasi;

  /// Dolu ise tercih kaydı bu tamamlanana kadar bekler.
  Completer<void>? bekleyen;

  Profil _profil(String id) => Profil(
    id: id,
    rol: rol,
    adSoyad: adSoyad,
    eposta: id,
    telefon: telefon,
    vergiNo: kurulusId == null ? null : '1234567890',
    durum: durum,
    durumNotu: not,
  );

  @override
  Future<KendiBilgim> kendim(String id) async {
    okunma++;
    if (hata case final hata?) throw hata;
    return (profil: _profil(id), yetkiler: yetkiler, kurulusId: kurulusId);
  }

  @override
  Future<ProfilAyrintisi> ayrintilar(String id) async {
    if (hata case final hata?) throw hata;
    return (
      profil: _profil(id),
      kurum: rol != Rol.kurum
          ? null
          : Kurum(
              id: kurulusId!,
              ad: 'Şehir Hastanesi',
              sehirId: sehir.id,
              sehirAdi: sehir.ad,
              adres: adres,
              tanitim: tanitim,
            ),
      firma: rol != Rol.firma
          ? null
          : Firma(
              id: kurulusId!,
              ad: 'Işık Medikal',
              sehirId: sehir.id,
              sehirAdi: sehir.ad,
              tanitim: tanitim,
              kategoriler: const [],
              urunSayisi: 0,
            ),
    );
  }

  @override
  Future<void> profilKaydet(
    String id, {
    required String adSoyad,
    required String? telefon,
  }) async {
    if (profilHatasi case final hata?) throw hata;
    this
      ..adSoyad = adSoyad
      ..telefon = telefon;
  }

  @override
  Future<void> kurumKaydet(
    String id, {
    required int sehirId,
    required String adres,
    required String tanitim,
  }) async {
    await firmaKaydet(id, sehirId: sehirId, tanitim: tanitim);
    this.adres = adres;
  }

  @override
  Future<void> firmaKaydet(
    String id, {
    required int sehirId,
    required String tanitim,
  }) async {
    if (kurulusHatasi case final hata?) throw hata;
    this
      ..sehir = sahteSehirler.singleWhere((sehir) => sehir.id == sehirId)
      ..tanitim = tanitim;
  }

  @override
  Future<BildirimTercihi> tercih(String id) async {
    if (hata case final hata?) throw hata;
    return tercihler;
  }

  @override
  Future<void> tercihKaydet(
    String id,
    TercihTuru tur, {
    required bool acik,
  }) async {
    await bekleyen?.future;
    if (tercihHatasi case final hata?) throw hata;
    tercihler = tercihler.degistir(tur, acik: acik);
  }
}

const sahteSehirler = [
  Sehir(id: 6, ad: 'Ankara'),
  Sehir(id: 34, ad: 'İstanbul'),
];

class SahteKatalogRepository implements KatalogRepository {
  Object? hata;
  int okunma = 0;
  List<Kategori> liste = const [cerrahi, laboratuvar, pasifKategori];

  @override
  Future<List<Sehir>> sehirler() async {
    if (hata case final hata?) throw hata;
    return sahteSehirler;
  }

  @override
  Future<List<Kategori>> kategoriler() async {
    okunma++;
    if (hata case final hata?) throw hata;
    return liste;
  }

  @override
  Future<List<UrunTuru>> urunTurleri() async {
    if (hata case final hata?) throw hata;
    return const [];
  }
}

const cerrahi = Kategori(
  id: 1,
  ad: 'Cerrahi Malzeme',
  renk: '#0F6B70',
  gorsel: null,
  aktif: true,
);
const laboratuvar = Kategori(
  id: 2,
  ad: 'Laboratuvar',
  renk: '#6A3F9C',
  gorsel: null,
  aktif: true,
);
const pasifKategori = Kategori(
  id: 3,
  ad: 'Eski Kategori',
  renk: '#9A4D08',
  gorsel: null,
  aktif: false,
);

/// Ürünleri bellekte tutar. Ekranın listeyi gerçekten yeniden okuduğu böyle görülür.
class SahteUrunRepository implements UrunRepository {
  List<Urun> urunler = [];

  /// Dolu ise okuma bu hatayla biter.
  Object? hata;

  /// Dolu ise ekleme, güncelleme ve silme bu hatayla biter.
  Object? yazmaHatasi;

  /// Dolu ise okuma bu tamamlanana kadar bekler.
  Completer<void>? bekleyen;

  void koy(
    String ad, {
    Kategori kategori = cerrahi,
    String firmaId = 'firma-1',
    String aciklama = 'Kutuda 50 çift.',
  }) => urunler.add(
    Urun(
      id: 'urun-${urunler.length + 1}',
      firmaId: firmaId,
      kategori: kategori,
      ad: ad,
      aciklama: aciklama,
    ),
  );

  Kategori _kategori(int id) =>
      [cerrahi, laboratuvar, pasifKategori].singleWhere((k) => k.id == id);

  void _yaz() {
    if (yazmaHatasi case final hata?) throw hata;
  }

  @override
  Future<List<Urun>> firmaninUrunleri(String firmaId) async {
    await bekleyen?.future;
    if (hata case final hata?) throw hata;
    return urunleriSirala(urunler.where((u) => u.firmaId == firmaId));
  }

  @override
  Future<void> ekle({
    required String firmaId,
    required int kategoriId,
    required String ad,
    required String aciklama,
  }) async {
    _yaz();
    koy(
      ad,
      kategori: _kategori(kategoriId),
      firmaId: firmaId,
      aciklama: aciklama,
    );
  }

  @override
  Future<void> guncelle(
    String id, {
    required int kategoriId,
    required String ad,
    required String aciklama,
  }) async {
    _yaz();
    final sira = urunler.indexWhere((u) => u.id == id);
    urunler[sira] = Urun(
      id: id,
      firmaId: urunler[sira].firmaId,
      kategori: _kategori(kategoriId),
      ad: ad,
      aciklama: aciklama,
    );
  }

  @override
  Future<void> sil(String id) async {
    _yaz();
    urunler.removeWhere((u) => u.id == id);
  }
}

class SahteFirmaRepository implements FirmaRepository {
  final _kayitlar = <FirmaDetayi>[];
  Object? hata;

  void bosalt() => _kayitlar.clear();

  /// Sıra, eklenme sırasıdır. Gerçeğinde veritabanından gelen liste ada göre sıralanır.
  void koy(
    String ad, {
    Sehir sehir = const Sehir(id: 34, ad: 'İstanbul'),
    String tanitim = '',
    Map<String, Kategori> urunler = const {},
  }) {
    final id = 'firma-${_kayitlar.length + 1}';
    _kayitlar.add((
      firma: Firma(
        id: id,
        ad: ad,
        sehirId: sehir.id,
        sehirAdi: sehir.ad,
        tanitim: tanitim,
        kategoriler: urunler.values.toSet().toList(),
        urunSayisi: urunler.length,
      ),
      urunler: [
        for (final MapEntry(key: urun, value: kategori) in urunler.entries)
          Urun(
            id: '$id-$urun',
            firmaId: id,
            kategori: kategori,
            ad: urun,
            aciklama: 'Ürün açıklaması.',
          ),
      ],
    ));
  }

  @override
  Future<List<Firma>> firmalar() async {
    if (hata case final hata?) throw hata;
    return [for (final kayit in _kayitlar) kayit.firma];
  }

  @override
  Future<FirmaDetayi> detay(String id) async {
    if (hata case final hata?) throw hata;
    return _kayitlar.firstWhere(
      (kayit) => kayit.firma.id == id,
      orElse: () => throw const KuralHatasi('Bu firma bulunamadı.'),
    );
  }
}
