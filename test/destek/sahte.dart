import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/ana_sayfa_ozeti.dart';
import 'package:medihale_mobil/models/bildirim.dart';
import 'package:medihale_mobil/models/bildirim_tercihi.dart';
import 'package:medihale_mobil/models/firma.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/ihale.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/ihale_sorusu.dart';
import 'package:medihale_mobil/models/islem_kaydi.dart';
import 'package:medihale_mobil/models/kategori.dart';
import 'package:medihale_mobil/models/kullanici.dart';
import 'package:medihale_mobil/models/kurum.dart';
import 'package:medihale_mobil/models/profil.dart';
import 'package:medihale_mobil/models/rapor.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/sehir.dart';
import 'package:medihale_mobil/models/teklif.dart';
import 'package:medihale_mobil/models/teklif_araligi.dart';
import 'package:medihale_mobil/models/teklif_sonucu.dart';
import 'package:medihale_mobil/models/urun.dart';
import 'package:medihale_mobil/models/urun_turu.dart';
import 'package:medihale_mobil/models/yetki.dart';
import 'package:medihale_mobil/repositories/bildirim_repository.dart';
import 'package:medihale_mobil/repositories/firma_repository.dart';
import 'package:medihale_mobil/repositories/ihale_repository.dart';
import 'package:medihale_mobil/repositories/katalog_repository.dart';
import 'package:medihale_mobil/repositories/kayit_repository.dart';
import 'package:medihale_mobil/repositories/kullanici_repository.dart';
import 'package:medihale_mobil/repositories/profil_repository.dart';
import 'package:medihale_mobil/repositories/rapor_repository.dart';
import 'package:medihale_mobil/repositories/rol_repository.dart';
import 'package:medihale_mobil/repositories/soru_repository.dart';
import 'package:medihale_mobil/repositories/teklif_repository.dart';
import 'package:medihale_mobil/repositories/urun_repository.dart';
import 'package:medihale_mobil/services/auth_service.dart';
import 'package:medihale_mobil/uygulama.dart';

import 'dokuman.dart' as dokuman;
import 'ekran.dart';

/// Widget testlerinde Supabase'in yerine geçen parçalar.
class Sahte {
  final auth = SahteAuthService();
  final profil = SahteProfilRepository();
  final katalog = SahteKatalogRepository();
  final urun = SahteUrunRepository();
  final firma = SahteFirmaRepository();
  final ihale = SahteIhaleRepository();
  late final teklif = SahteTeklifRepository(ihale);
  final kullanici = SahteKullaniciRepository();
  late final rol = SahteRolRepository(kullanici);
  final bildirim = SahteBildirimRepository();
  final soru = SahteSoruRepository();
  late final rapor = SahteRaporRepository(profil);
  final kayit = SahteKayitRepository();

  List<Override> get overrides => [
    authServiceProvider.overrideWithValue(auth),
    profilRepositoryProvider.overrideWithValue(profil),
    katalogRepositoryProvider.overrideWithValue(katalog),
    urunRepositoryProvider.overrideWithValue(urun),
    firmaRepositoryProvider.overrideWithValue(firma),
    ihaleRepositoryProvider.overrideWithValue(ihale),
    teklifRepositoryProvider.overrideWithValue(teklif),
    kullaniciRepositoryProvider.overrideWithValue(kullanici),
    rolRepositoryProvider.overrideWithValue(rol),
    bildirimRepositoryProvider.overrideWithValue(bildirim),
    soruRepositoryProvider.overrideWithValue(soru),
    raporRepositoryProvider.overrideWithValue(rapor),
    kayitRepositoryProvider.overrideWithValue(kayit),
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
      ..yetkiler = yetkiler ?? dokuman.rolYetkileri()[rol]!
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

  /// Dolu ise ekleme ve güncelleme bu hatayla biter.
  Object? yazmaHatasi;
  int okunma = 0;
  List<Kategori> liste = const [cerrahi, laboratuvar, pasifKategori];
  List<UrunTuru> turler = const [eldiven, makas, biyokimyaKiti, pasifTur];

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
    return turler;
  }

  void _yaz() {
    if (yazmaHatasi case final hata?) throw hata;
  }

  @override
  Future<void> kategoriKaydet({
    int? id,
    required String ad,
    required String renk,
  }) async {
    _yaz();
    final eski = liste.where((kategori) => kategori.id == id).firstOrNull;
    final yeni = Kategori(
      id: id ?? liste.length + 1,
      ad: ad,
      renk: renk,
      gorsel: eski?.gorsel,
      aktif: eski?.aktif ?? true,
    );
    liste = [
      for (final kategori in liste) kategori == eski ? yeni : kategori,
      if (eski == null) yeni,
    ];
  }

  @override
  Future<void> kategoriAktifligi(int id, {required bool aktif}) async {
    _yaz();
    liste = [
      for (final kategori in liste)
        kategori.id != id
            ? kategori
            : Kategori(
                id: id,
                ad: kategori.ad,
                renk: kategori.renk,
                gorsel: kategori.gorsel,
                aktif: aktif,
              ),
    ];
  }

  @override
  Future<void> urunTuruKaydet({
    int? id,
    required int kategoriId,
    required String ad,
    required String birim,
  }) async {
    _yaz();
    final eski = turler.where((tur) => tur.id == id).firstOrNull;
    final yeni = UrunTuru(
      id: id ?? 100 + turler.length,
      kategoriId: kategoriId,
      ad: ad,
      birim: birim,
      gorsel: eski?.gorsel,
      aktif: eski?.aktif ?? true,
    );
    turler = [
      for (final tur in turler) tur == eski ? yeni : tur,
      if (eski == null) yeni,
    ];
  }

  @override
  Future<void> urunTuruAktifligi(int id, {required bool aktif}) async {
    _yaz();
    turler = [
      for (final tur in turler)
        tur.id != id
            ? tur
            : UrunTuru(
                id: id,
                kategoriId: tur.kategoriId,
                ad: tur.ad,
                birim: tur.birim,
                gorsel: tur.gorsel,
                aktif: aktif,
              ),
    ];
  }
}

/// Hesapları bellekte tutar. Sıra eklenme sırasıdır, gerçeğinde veritabanı sıralar.
class SahteKullaniciRepository implements KullaniciRepository {
  final _hesaplar = <Kullanici>[];

  /// Dolu ise okuma, sonraki sayfa veya yazma bu hatayla biter.
  Object? hata;
  Object? devamHatasi;
  Object? yazmaHatasi;

  /// Dolu ise liste okuması veya yazma bu tamamlanana kadar bekler.
  Completer<void>? bekleyenListe;
  Completer<void>? bekleyenYazma;

  /// Son askıya almada yazılan neden.
  String? neden;

  /// Kimlik verilmezse `hesap-1`den başlar.
  void koy(
    Rol rol, {
    String? id,
    HesapDurumu durum = HesapDurumu.beklemede,
    String adSoyad = 'Ayşe Yılmaz',
    String? kurulus,
    String? eposta,
    String? telefon,
    String? not,
  }) {
    final kurulusu = rol == Rol.kurum || rol == Rol.firma;
    final no = _hesaplar.length + 1;
    _hesaplar.add(
      Kullanici(
        id: id ?? 'hesap-$no',
        adSoyad: adSoyad,
        eposta: eposta ?? 'hesap$no@ornek.test',
        telefon: telefon,
        vergiNo: kurulusu ? '1234567890' : null,
        rol: rol,
        durum: durum,
        durumNotu: not,
        kurulusAdi: kurulusu ? kurulus ?? 'Kuruluş $no' : null,
        sehirAdi: kurulusu ? 'İstanbul' : null,
        olusturuldu: DateTime(2027, 1, 4, 9),
      ),
    );
  }

  /// Başka bir yöneticinin yaptığı değişiklik gibi, uygulamanın haberi olmaz.
  void degistir(String id, {HesapDurumu? durum, String? not, Rol? rol}) {
    final sira = _hesaplar.indexWhere((hesap) => hesap.id == id);
    final eski = _hesaplar[sira];
    _hesaplar[sira] = Kullanici(
      id: eski.id,
      adSoyad: eski.adSoyad,
      eposta: eski.eposta,
      telefon: eski.telefon,
      vergiNo: eski.vergiNo,
      rol: rol ?? eski.rol,
      durum: durum ?? eski.durum,
      durumNotu: durum == null ? eski.durumNotu : not,
      kurulusAdi: eski.kurulusAdi,
      sehirAdi: eski.sehirAdi,
      olusturuldu: eski.olusturuldu,
    );
  }

  Kullanici bul(String id) => _hesaplar.firstWhere(
    (hesap) => hesap.id == id,
    orElse: () => throw const KuralHatasi('Bu hesap bulunamadı.'),
  );

  @override
  Future<List<Kullanici>> kullanicilar(
    HesapDurumu durum, {
    int atla = 0,
  }) async {
    await bekleyenListe?.future;
    if (hata case final hata?) throw hata;
    if (atla > 0) {
      if (devamHatasi case final hata?) throw hata;
    }
    return _hesaplar
        .where((hesap) => hesap.durum == durum)
        .skip(atla)
        .take(KullaniciRepository.sayfaBoyu)
        .toList();
  }

  @override
  Future<int> sayisi(HesapDurumu durum) async {
    if (hata case final hata?) throw hata;
    return _hesaplar.where((hesap) => hesap.durum == durum).length;
  }

  @override
  Future<Kullanici> kullanici(String id) async {
    if (hata case final hata?) throw hata;
    return bul(id);
  }

  @override
  Future<void> durumDegistir(
    String id,
    HesapDurumu durum, {
    String? neden,
  }) async {
    await bekleyenYazma?.future;
    if (yazmaHatasi case final hata?) throw hata;
    this.neden = neden;
    degistir(id, durum: durum, not: neden);
  }
}

/// Başlangıç yetkileri docs/06 tablosundan gelir.
class SahteRolRepository implements RolRepository {
  SahteRolRepository(this._kullanicilar);

  final SahteKullaniciRepository _kullanicilar;
  final RolYetkileri yetkileri = dokuman.rolYetkileri();

  Object? hata;
  Object? yazmaHatasi;
  Completer<void>? bekleyenYazma;

  final istekler = <({Rol rol, String yetki, bool acik})>[];

  @override
  Future<List<YetkiTanimi>> yetkiler() async {
    if (hata case final hata?) throw hata;
    return dokuman.yetkiTablosu();
  }

  @override
  Future<RolYetkileri> rolYetkileri() async => {...yetkileri};

  @override
  Future<void> yetkiDegistir(
    Rol rol,
    String yetki, {
    required bool acik,
  }) async {
    istekler.add((rol: rol, yetki: yetki, acik: acik));
    await bekleyenYazma?.future;
    if (yazmaHatasi case final hata?) throw hata;
    yetkileri[rol] = {
      ...yetkileri[rol]!.where((kod) => kod != yetki),
      if (acik) yetki,
    };
  }

  @override
  Future<void> rolDegistir(String profilId, Rol rol) async {
    await bekleyenYazma?.future;
    if (yazmaHatasi case final hata?) throw hata;
    _kullanicilar.degistir(profilId, rol: rol);
  }
}

const eldiven = UrunTuru(
  id: 11,
  kategoriId: 1,
  ad: 'Cerrahi eldiven',
  birim: 'çift',
  gorsel: 'cerrahi-eldiven.jpg',
  aktif: true,
);
const makas = UrunTuru(
  id: 12,
  kategoriId: 1,
  ad: 'Cerrahi makas',
  birim: 'adet',
  gorsel: null,
  aktif: true,
);
const biyokimyaKiti = UrunTuru(
  id: 21,
  kategoriId: 2,
  ad: 'Biyokimya kiti',
  birim: 'kutu',
  gorsel: null,
  aktif: true,
);
const pasifTur = UrunTuru(
  id: 13,
  kategoriId: 1,
  ad: 'Eski ürün türü',
  birim: 'adet',
  gorsel: null,
  aktif: false,
);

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

/// Sahte ihale ve yalnızca bazı rollerin gördüğü bilgileri.
class SahteIhale {
  SahteIhale(
    this.ihale, {
    this.sartlar = const [],
    this.soruSayisi = 0,
    this.teklifSayisi = 0,
    this.sonucSecildi = false,
    this.teklifSonucu,
  });

  Ihale ihale;
  List<String> sartlar;
  int soruSayisi;
  int teklifSayisi;
  bool sonucSecildi;

  /// Giriş yapan firmanın teklifi, vermediyse `null`.
  TeklifSonucu? teklifSonucu;
}

class SahteIhaleRepository implements IhaleRepository {
  final kayitlar = <SahteIhale>[];

  /// Dolu ise okuma, sonraki sayfa veya yazma bu hatayla biter.
  Object? hata;
  Object? devamHatasi;
  Object? yazmaHatasi;

  /// Dolu ise arama veya yazma bu tamamlanana kadar bekler.
  Completer<void>? bekleyenArama;
  Completer<void>? bekleyenYazma;

  final aramalar = <IhaleSuzgeci>[];
  final teklifSayisiIstekleri = <String>[];

  /// Son kaydedilen formun içeriği.
  IhaleTaslagi? taslak;
  String? iptalNedeni;

  SahteIhale koy(
    String baslik, {
    IhaleDurumu durum = IhaleDurumu.acik,
    int kalanGun = 20,
    String kurumId = 'kurum-1',
    Kategori kategori = cerrahi,
    UrunTuru tur = eldiven,
    String aciklama = 'Ameliyathane için alınacaktır.',
    String? iptalNedeni,
    bool takipte = false,
    List<String> sartlar = const [],
  }) {
    final yayin = DateTime(2027, 1, 4);
    final kayit = SahteIhale(
      Ihale(
        id: 'ihale-${kayitlar.length + 1}',
        kurumId: kurumId,
        kurumAdi: 'Şehir Hastanesi',
        sehirAdi: 'İstanbul',
        kategoriId: kategori.id,
        kategoriAdi: kategori.ad,
        kategoriRengi: kategori.renk,
        urunTuruId: tur.id,
        urunAdi: tur.ad,
        birim: tur.birim,
        gorsel: tur.gorsel,
        baslik: baslik,
        aciklama: aciklama,
        miktar: 5000,
        yayinTarihi: yayin,
        sonTarih: DateTime(2027, 2, 1 + kalanGun),
        durum: durum,
        kalanGun: kalanGun,
        iptalNedeni: iptalNedeni,
        takipte: takipte,
      ),
      sartlar: sartlar,
    );
    kayitlar.add(kayit);
    return kayit;
  }

  SahteIhale _bul(String id) => kayitlar.firstWhere(
    (kayit) => kayit.ihale.id == id,
    orElse: () => throw const KuralHatasi('Bu ihale artık yok.'),
  );

  Future<void> _yaz() async {
    await bekleyenYazma?.future;
    if (yazmaHatasi case final hata?) throw hata;
  }

  @override
  Future<List<Ihale>> ara(IhaleSuzgeci suzgec, {int atla = 0}) async {
    aramalar.add(suzgec);
    final bulunan = [
      for (final SahteIhale(:ihale) in kayitlar)
        if ((suzgec.durum == null || ihale.durum == suzgec.durum) &&
            (suzgec.kategoriId == null ||
                ihale.kategoriId == suzgec.kategoriId) &&
            ihale.baslik.toLowerCase().contains(suzgec.kelime.toLowerCase()))
          ihale,
    ];
    await bekleyenArama?.future;
    if (hata case final hata?) throw hata;
    if (atla > 0) {
      if (devamHatasi case final hata?) throw hata;
    }
    return bulunan.skip(atla).take(IhaleRepository.sayfaBoyu).toList();
  }

  @override
  Future<({SonucluIhale kayit, List<IhaleSarti> sartlar})> detay(
    String id,
  ) async {
    if (hata case final hata?) throw hata;
    final kayit = _bul(id);
    return (
      kayit: (ihale: kayit.ihale, sonucSecildi: kayit.sonucSecildi),
      sartlar: [
        for (final (sira, metin) in kayit.sartlar.indexed)
          IhaleSarti(id: '$id-$sira', sira: sira + 1, metin: metin),
      ],
    );
  }

  @override
  Future<List<SonucluIhale>> kurumunIhaleleri(String kurumId) async {
    if (hata case final hata?) throw hata;
    return [
      for (final SahteIhale(:ihale, :sonucSecildi) in kayitlar)
        if (ihale.kurumId == kurumId)
          (ihale: ihale, sonucSecildi: sonucSecildi),
    ];
  }

  @override
  Future<List<Ihale>> takipEdilenler() async {
    if (hata case final hata?) throw hata;
    return [
      for (final SahteIhale(:ihale) in kayitlar)
        if (ihale.takipte) ihale,
    ];
  }

  /// Ana sayfanın kısa listelerinden son isteneni.
  String? kisaListe;

  Future<List<Ihale>> _kisa(String ad, bool Function(Ihale ihale) uyar) async {
    kisaListe = ad;
    if (hata case final hata?) throw hata;
    return [
      for (final SahteIhale(:ihale) in kayitlar)
        if (uyar(ihale)) ihale,
    ].take(IhaleRepository.kisaListeBoyu).toList();
  }

  @override
  Future<List<Ihale>> alandakiAciklar(Set<int> kategoriler) => _kisa(
    'alandakiAciklar',
    (ihale) =>
        ihale.durum == IhaleDurumu.acik &&
        kategoriler.contains(ihale.kategoriId),
  );

  @override
  Future<List<Ihale>> sonAcilanlar() => _kisa('sonAcilanlar', (_) => true);

  @override
  Future<List<Ihale>> sonKapananlar() =>
      _kisa('sonKapananlar', (ihale) => ihale.durum == IhaleDurumu.kapali);

  @override
  Future<int> soruSayisi(String ihaleId) async => _bul(ihaleId).soruSayisi;

  @override
  Future<int> teklifSayisi(String ihaleId) async {
    teklifSayisiIstekleri.add(ihaleId);
    return _bul(ihaleId).teklifSayisi;
  }

  @override
  Future<Map<String, TeklifSonucu>> tekliflerininSonuclari(
    String firmaId, {
    String? ihaleId,
  }) async => {
    for (final SahteIhale(:ihale, :teklifSonucu) in kayitlar)
      if (ihaleId == null || ihale.id == ihaleId) ihale.id: ?teklifSonucu,
  };

  @override
  Future<String> kaydet(IhaleTaslagi taslak, {String? id}) async {
    await _yaz();
    this.taslak = taslak;
    final tur = [
      eldiven,
      makas,
      biyokimyaKiti,
    ].singleWhere((tur) => tur.id == taslak.urunTuruId);
    final kategori = [
      cerrahi,
      laboratuvar,
    ].singleWhere((kategori) => kategori.id == taslak.kategoriId);
    if (id == null) {
      return koy(
        taslak.baslik,
        kategori: kategori,
        tur: tur,
        aciklama: taslak.aciklama,
        sartlar: taslak.sartlar,
      ).ihale.id;
    }
    _degistir(_bul(id), baslik: taslak.baslik, sartlar: taslak.sartlar);
    return id;
  }

  @override
  Future<void> iptalEt(String id, {required String neden}) async {
    await _yaz();
    iptalNedeni = neden;
    _degistir(_bul(id), durum: IhaleDurumu.iptal, iptalNedeni: neden);
  }

  @override
  Future<void> sil(String id) async {
    await _yaz();
    kayitlar.remove(_bul(id));
  }

  @override
  Future<void> takipEt(String ihaleId, {required String profilId}) async {
    await _yaz();
    _degistir(_bul(ihaleId), takipte: true);
  }

  @override
  Future<void> takibiBirak(String ihaleId, {required String profilId}) async {
    await _yaz();
    _degistir(_bul(ihaleId), takipte: false);
  }

  void _degistir(
    SahteIhale kayit, {
    String? baslik,
    IhaleDurumu? durum,
    String? iptalNedeni,
    bool? takipte,
    List<String>? sartlar,
  }) {
    final eski = kayit.ihale;
    kayit
      ..sartlar = sartlar ?? kayit.sartlar
      ..ihale = Ihale(
        id: eski.id,
        kurumId: eski.kurumId,
        kurumAdi: eski.kurumAdi,
        sehirAdi: eski.sehirAdi,
        kategoriId: eski.kategoriId,
        kategoriAdi: eski.kategoriAdi,
        kategoriRengi: eski.kategoriRengi,
        urunTuruId: eski.urunTuruId,
        urunAdi: eski.urunAdi,
        birim: eski.birim,
        gorsel: eski.gorsel,
        baslik: baslik ?? eski.baslik,
        aciklama: eski.aciklama,
        miktar: eski.miktar,
        yayinTarihi: eski.yayinTarihi,
        sonTarih: eski.sonTarih,
        durum: durum ?? eski.durum,
        kalanGun: eski.kalanGun,
        iptalNedeni: iptalNedeni ?? eski.iptalNedeni,
        takipte: takipte ?? eski.takipte,
      );
  }
}

typedef _TeklifKaydi = ({
  SahteIhale ihale,
  String id,
  String firmaId,
  String firmaAdi,
  int birimFiyatKurus,
  int teslimGunu,
  String aciklama,
  List<({bool karsiliyor, String aciklama})> yanitlar,
  TeklifSonucu sonuc,
  bool guncellendi,
});

/// Teklifleri bellekte tutar. İhaledeki sayıyı ve sonucu da günceller, böylece ekranların
/// teklif işleminden sonra gerçekten yenilendiği görülür.
class SahteTeklifRepository implements TeklifRepository {
  SahteTeklifRepository(this._ihaleler);

  final SahteIhaleRepository _ihaleler;
  final _kayitlar = <_TeklifKaydi>[];
  final _sonuclar = <String, IhaleSonucu>{};

  /// Dolu ise okuma, aralık veya yazma bu hatayla biter.
  Object? hata;
  Object? aralikHatasi;
  Object? yazmaHatasi;

  /// Dolu ise yazma bu tamamlanana kadar bekler.
  Completer<void>? bekleyenYazma;

  TeklifAraligi? onerilen;

  /// Son gönderilen form.
  TeklifTaslagi? taslak;
  ({String teklifId, String gerekce})? secim;
  final listeIstekleri = <String>[];

  /// Teklifin kimliği `teklif-1`den başlar. Firma, `firma-1` giriş yapan firmadır.
  void koy(
    SahteIhale ihale, {
    String firmaId = 'firma-1',
    String firmaAdi = 'Işık Medikal',
    int birimFiyatKurus = 4850,
    int teslimGunu = 10,
    String aciklama = '',
    List<({bool karsiliyor, String aciklama})>? yanitlar,
    TeklifSonucu sonuc = TeklifSonucu.bekliyor,
    bool guncellendi = false,
  }) {
    _kayitlar.add((
      ihale: ihale,
      id: 'teklif-${_kayitlar.length + 1}',
      firmaId: firmaId,
      firmaAdi: firmaAdi,
      birimFiyatKurus: birimFiyatKurus,
      teslimGunu: teslimGunu,
      aciklama: aciklama,
      yanitlar:
          yanitlar ??
          [for (final _ in ihale.sartlar) (karsiliyor: true, aciklama: '')],
      sonuc: sonuc,
      guncellendi: guncellendi,
    ));
    _ihaleyiGuncelle(ihale);
  }

  void _ihaleyiGuncelle(SahteIhale ihale) {
    final teklifler = _kayitlar.where((kayit) => kayit.ihale == ihale);
    ihale
      ..teklifSayisi = teklifler.length
      ..teklifSonucu = teklifler
          .where((kayit) => kayit.firmaId == 'firma-1')
          .firstOrNull
          ?.sonuc;
  }

  TeklifDetayi _detay(_TeklifKaydi kayit) {
    final ihale = kayit.ihale.ihale;
    final verildi = DateTime(2027, 1, 5, 9, 30);
    return (
      teklif: Teklif(
        id: kayit.id,
        ihaleId: ihale.id,
        ihaleBasligi: ihale.baslik,
        ihaleDurumu: ihale.durum,
        sonTarih: ihale.sonTarih,
        kurumAdi: ihale.kurumAdi,
        firmaId: kayit.firmaId,
        firmaAdi: kayit.firmaAdi,
        urunId: 'urun-1',
        urunAdi: 'Steril eldiven',
        birimFiyatKurus: kayit.birimFiyatKurus,
        miktar: ihale.miktar,
        birim: ihale.birim,
        toplamKurus: ihale.miktar * kayit.birimFiyatKurus,
        teslimGunu: kayit.teslimGunu,
        aciklama: kayit.aciklama,
        sonuc: kayit.sonuc,
        verildi: verildi,
        guncellendi: kayit.guncellendi
            ? verildi.add(const Duration(days: 1))
            : verildi,
      ),
      yanitlar: [
        for (final (sira, yanit) in kayit.yanitlar.indexed)
          SartYaniti(
            sartId: '${ihale.id}-$sira',
            sira: sira + 1,
            sartMetni: kayit.ihale.sartlar[sira],
            karsiliyor: yanit.karsiliyor,
            aciklama: yanit.aciklama,
          ),
      ],
    );
  }

  void _oku() {
    if (hata case final hata?) throw hata;
  }

  Future<void> _yaz() async {
    await bekleyenYazma?.future;
    if (yazmaHatasi case final hata?) throw hata;
  }

  @override
  Future<List<Teklif>> firmaninTeklifleri(String firmaId) async {
    _oku();
    return [
      for (final kayit in _kayitlar)
        if (kayit.firmaId == firmaId) _detay(kayit).teklif,
    ];
  }

  @override
  Future<List<GelenTeklif>> ihaleninTeklifleri(String ihaleId) async {
    listeIstekleri.add(ihaleId);
    _oku();
    return [
      for (final kayit in _kayitlar)
        if (kayit.ihale.ihale.id == ihaleId)
          GelenTeklif(
            _detay(kayit).teklif,
            sartSayisi: kayit.yanitlar.length,
            karsilanan: kayit.yanitlar.where((y) => y.karsiliyor).length,
          ),
    ];
  }

  @override
  Future<TeklifDetayi> detay(String id) async {
    _oku();
    return _detay(
      _kayitlar.firstWhere(
        (kayit) => kayit.id == id,
        orElse: () => throw const KuralHatasi('Teklif bulunamadı.'),
      ),
    );
  }

  @override
  Future<TeklifDetayi?> firmaninTeklifi(
    String ihaleId, {
    required String firmaId,
  }) async {
    _oku();
    final kayit = _kayitlar
        .where((k) => k.ihale.ihale.id == ihaleId && k.firmaId == firmaId)
        .firstOrNull;
    return kayit == null ? null : _detay(kayit);
  }

  @override
  Future<void> ver(String ihaleId, TeklifTaslagi taslak) async {
    await _yaz();
    this.taslak = taslak;
    final ihale = _ihaleler._bul(ihaleId);
    final sira = _kayitlar.indexWhere(
      (k) => k.ihale == ihale && k.firmaId == 'firma-1',
    );
    koy(
      ihale,
      birimFiyatKurus: taslak.birimFiyatKurus,
      teslimGunu: taslak.teslimGunu,
      aciklama: taslak.aciklama,
      yanitlar: [
        for (final yanit in taslak.yanitlar)
          (karsiliyor: yanit.karsiliyor, aciklama: yanit.aciklama),
      ],
      guncellendi: sira >= 0,
    );
    if (sira < 0) return;
    final yeni = _kayitlar.removeLast();
    final eski = _kayitlar[sira];
    _kayitlar[sira] = (
      ihale: eski.ihale,
      id: eski.id,
      firmaId: eski.firmaId,
      firmaAdi: eski.firmaAdi,
      birimFiyatKurus: yeni.birimFiyatKurus,
      teslimGunu: yeni.teslimGunu,
      aciklama: yeni.aciklama,
      yanitlar: yeni.yanitlar,
      sonuc: eski.sonuc,
      guncellendi: true,
    );
    _ihaleyiGuncelle(ihale);
  }

  @override
  Future<void> geriCek(String ihaleId) async {
    await _yaz();
    final ihale = _ihaleler._bul(ihaleId);
    _kayitlar.removeWhere((k) => k.ihale == ihale && k.firmaId == 'firma-1');
    _ihaleyiGuncelle(ihale);
  }

  @override
  Future<TeklifAraligi?> aralik(String ihaleId) async {
    if (aralikHatasi case final hata?) throw hata;
    return onerilen;
  }

  @override
  Future<void> kazananSec(
    String ihaleId, {
    required String teklifId,
    required String gerekce,
  }) async {
    await _yaz();
    secim = (teklifId: teklifId, gerekce: gerekce);
    _sonuclar[ihaleId] = IhaleSonucu(
      ihaleId: ihaleId,
      teklifId: teklifId,
      gerekce: gerekce,
      secildi: DateTime(2027, 2, 22, 14, 30),
    );
    _ihaleler._bul(ihaleId).sonucSecildi = true;
  }

  @override
  Future<IhaleSonucu?> ihaleSonucu(String ihaleId) async => _sonuclar[ihaleId];
}

/// Bildirimleri bellekte tutar, en yenisi baştadır.
class SahteBildirimRepository implements BildirimRepository {
  final kayitlar = <Bildirim>[];
  final _akis = StreamController<Bildirim?>.broadcast();

  /// Dolu ise okuma, sonraki sayfa veya yazma bu hatayla biter.
  Object? hata;
  Object? devamHatasi;
  Object? yazmaHatasi;

  /// Dolu ise yazma bu tamamlanana kadar bekler.
  Completer<void>? bekleyenYazma;

  /// Kanalı açık olan hesaplar.
  final dinleyenler = <String>[];

  Bildirim koy(
    String metin, {
    BildirimTuru tur = BildirimTuru.yeniIhale,
    String? ihaleId = 'ihale-1',
    bool okundu = false,
  }) {
    final bildirim = Bildirim(
      id: 'bildirim-${kayitlar.length + 1}',
      ihaleId: ihaleId,
      tur: tur,
      metin: metin,
      okundu: okundu,
      olusturuldu: DateTime(2027, 1, 4, 14, 30),
    );
    kayitlar.insert(0, bildirim);
    return bildirim;
  }

  /// Uygulama açıkken gelen bildirim.
  void gelir(String metin, {BildirimTuru tur = BildirimTuru.yeniIhale}) =>
      _akis.add(koy(metin, tur: tur));

  /// Kopan bağlantı geri geldi.
  void yenidenBaglan() => _akis.add(null);

  Future<void> _yaz() async {
    await bekleyenYazma?.future;
    if (yazmaHatasi case final hata?) throw hata;
  }

  @override
  Future<List<Bildirim>> bildirimler({int atla = 0}) async {
    if (hata case final hata?) throw hata;
    if (atla > 0) {
      if (devamHatasi case final hata?) throw hata;
    }
    return kayitlar.skip(atla).take(BildirimRepository.sayfaBoyu).toList();
  }

  @override
  Future<int> okunmamisSayisi() async {
    if (hata case final hata?) throw hata;
    return kayitlar.where((kayit) => !kayit.okundu).length;
  }

  @override
  Future<void> okunduYap(String id) async {
    await _yaz();
    final sira = kayitlar.indexWhere((kayit) => kayit.id == id);
    kayitlar[sira] = kayitlar[sira].okunmus();
  }

  @override
  Future<void> hepsiniOkunduYap() async {
    await _yaz();
    for (final (sira, kayit) in kayitlar.indexed.toList()) {
      kayitlar[sira] = kayit.okunmus();
    }
  }

  @override
  Future<void> sil(String id) async {
    await _yaz();
    kayitlar.removeWhere((kayit) => kayit.id == id);
  }

  @override
  Stream<Bildirim?> yeniler(String profilId) {
    late final StreamController<Bildirim?> kanal;
    late final StreamSubscription<Bildirim?> abonelik;
    kanal = StreamController(
      onListen: () {
        dinleyenler.add(profilId);
        abonelik = _akis.stream.listen(kanal.add);
      },
      onCancel: () {
        dinleyenler.remove(profilId);
        return abonelik.cancel();
      },
    );
    return kanal.stream;
  }
}

class SahteSoruRepository implements SoruRepository {
  final kayitlar = <IhaleSorusu>[];

  /// Dolu ise okuma veya yazma bu hatayla biter.
  Object? hata;
  Object? yazmaHatasi;

  void koy(String soru, {String? yanit, bool benim = false}) => kayitlar.insert(
    0,
    IhaleSorusu(
      id: 'soru-${kayitlar.length + 1}',
      soru: soru,
      yanit: yanit,
      soruldu: DateTime(2027, 1, 4, 10),
      yanitlandi: yanit == null ? null : DateTime(2027, 1, 5, 11),
      benim: benim,
    ),
  );

  @override
  Future<List<IhaleSorusu>> sorular(String ihaleId) async {
    if (hata case final hata?) throw hata;
    return [...kayitlar];
  }

  @override
  Future<void> sor(String ihaleId, String soru) async {
    if (yazmaHatasi case final hata?) throw hata;
    koy(soru, benim: true);
  }

  @override
  Future<void> yanitla(String soruId, String yanit) async {
    if (yazmaHatasi case final hata?) throw hata;
    final sira = kayitlar.indexWhere((kayit) => kayit.id == soruId);
    final IhaleSorusu(:id, :soru, :soruldu, :benim) = kayitlar[sira];
    kayitlar[sira] = IhaleSorusu(
      id: id,
      soru: soru,
      yanit: yanit,
      soruldu: soruldu,
      yanitlandi: DateTime(2027, 1, 5, 11),
      benim: benim,
    );
  }
}

/// Ana sayfa sayılarının alan adları docs/modules/dashboard.md tablosundan gelir.
class SahteRaporRepository implements RaporRepository {
  SahteRaporRepository(this._profil);

  final SahteProfilRepository _profil;

  /// Yazılmayan alan 0'dır.
  Map<String, int> sayilar = {};

  /// Dönemin raporu. Yazılmayan dönemde ihale yoktur.
  Map<RaporDonemi, RaporOzeti> raporlar = {};

  Object? ozetHatasi;
  Object? hata;

  /// Dolu ise rapor bu tamamlanana kadar bekler.
  Completer<void>? bekleyen;
  int ozetOkunma = 0;

  @override
  Future<AnaSayfaOzeti> anaSayfa() async {
    ozetOkunma++;
    if (ozetHatasi case final hata?) throw hata;
    return AnaSayfaOzeti({
      for (final alan in dokuman.ozetAlanlari()[_profil.rol]!)
        alan: sayilar[alan] ?? 0,
    });
  }

  @override
  Future<RaporOzeti?> rapor(RaporDonemi donem) async {
    await bekleyen?.future;
    if (hata case final hata?) throw hata;
    return raporlar[donem];
  }

  @override
  Future<RaporOzeti> aralik(DateTime ilkGun, DateTime sonGun) =>
      throw UnimplementedError();
}

/// Kayıtları bellekte tutar, sıra eklenme sırasıdır.
class SahteKayitRepository implements KayitRepository {
  final _kayitlar = <IslemKaydi>[];
  Object? hata;
  Object? devamHatasi;
  final istekler = <KayitSuzgeci>[];

  void koy(
    String islem, {
    String aciklama = 'Eldiven Alımı ihalesini açtı.',
    String? ihaleId,
    String yapan = 'Ayşe Yılmaz',
    DateTime? zaman,
  }) => _kayitlar.add(
    IslemKaydi(
      id: 'kayit-${_kayitlar.length + 1}',
      yapanAdi: yapan,
      islem: islem,
      ihaleId: ihaleId,
      aciklama: aciklama,
      zaman: zaman ?? DateTime(2027, 1, 4, 14, 30),
    ),
  );

  @override
  Future<List<IslemKaydi>> kayitlar(KayitSuzgeci suzgec, {int atla = 0}) async {
    istekler.add(suzgec);
    if (hata case final hata?) throw hata;
    if (atla > 0) {
      if (devamHatasi case final hata?) throw hata;
    }
    return _kayitlar
        .where((kayit) => suzgec.islem == null || kayit.islem == suzgec.islem)
        .skip(atla)
        .take(KayitRepository.sayfaBoyu)
        .toList();
  }
}
