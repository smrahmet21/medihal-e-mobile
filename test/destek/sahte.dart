import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/profil.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/sehir.dart';
import 'package:medihale_mobil/repositories/katalog_repository.dart';
import 'package:medihale_mobil/repositories/profil_repository.dart';
import 'package:medihale_mobil/services/auth_service.dart';
import 'package:medihale_mobil/uygulama.dart';

import 'dokuman.dart';

/// Widget testlerinde Supabase'in yerine geçen parçalar.
class Sahte {
  final auth = SahteAuthService();
  final profil = SahteProfilRepository();
  final katalog = SahteKatalogRepository();

  List<Override> get overrides => [
    authServiceProvider.overrideWithValue(auth),
    profilRepositoryProvider.overrideWithValue(profil),
    katalogRepositoryProvider.overrideWithValue(katalog),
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

  /// Sonraki girişte veya açılışta bu hesap bulunur.
  void hesap(
    Rol rol, {
    HesapDurumu durum = HesapDurumu.onayli,
    String? not,
    Set<String>? yetkiler,
  }) {
    profil
      ..durum = durum
      ..rol = rol
      ..not = not
      ..yetkiler = yetkiler ?? rolYetkileri()[rol]!;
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

  @override
  Future<void> cikisYap() async => kullaniciId = null;
}

class SahteProfilRepository implements ProfilRepository {
  HesapDurumu durum = HesapDurumu.onayli;
  Rol rol = Rol.kurum;
  String? not;
  Set<String> yetkiler = const {};
  Object? hata;
  int okunma = 0;

  @override
  Future<({Profil profil, Set<String> yetkiler})> kendim(String id) async {
    okunma++;
    if (hata case final hata?) throw hata;
    return (
      profil: Profil(
        id: id,
        rol: rol,
        adSoyad: 'Deneme Kişisi',
        eposta: id,
        telefon: null,
        vergiNo: null,
        durum: durum,
        durumNotu: not,
      ),
      yetkiler: yetkiler,
    );
  }
}

class SahteKatalogRepository implements KatalogRepository {
  Object? hata;

  @override
  Future<List<Sehir>> sehirler() async {
    if (hata case final hata?) throw hata;
    return const [Sehir(id: 6, ad: 'Ankara'), Sehir(id: 34, ad: 'İstanbul')];
  }
}
