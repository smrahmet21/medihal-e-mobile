import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/hatalar.dart';
import '../models/rol.dart';
import 'supabase_service.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(supabaseProvider).auth),
);

/// Denetçi dışındaki hesapların kayıtta verdiği bilgiler.
typedef KurulusBilgisi = ({String ad, String vergiNo, int sehirId});

/// Supabase Auth. Oturum anahtarını cihazda supabase_flutter saklar ve yeniler.
class AuthService {
  const AuthService(this._auth);

  final GoTrueClient _auth;

  /// Giriş yapmış kullanıcının kimliği. İnternet olmasa da saklanan oturumdan okunur.
  String? get kullaniciId => _auth.currentUser?.id;

  /// Oturum açılınca, kapanınca veya yenilenince haber verir.
  /// Akış geçmiş olayları da baştan verdiği için olayın içeriğine değil [kullaniciId] değerine bakılır.
  /// Ağ hataları da bu akıştan gelir, oturumu kapatmadıkları için atılır.
  Stream<void> get oturumDegisimi =>
      _auth.onAuthStateChange.handleError((Object _) {});

  Future<void> girisYap({required String eposta, required String sifre}) =>
      hatayiCevirerek(
        () => _auth.signInWithPassword(email: eposta, password: sifre),
      );

  /// Hesap beklemede başlar (G20). `profil` ve kuruluş satırını veritabanı tetikleyicisi oluşturur.
  Future<void> kayitOl({
    required Rol rol,
    required String adSoyad,
    required String eposta,
    required String sifre,
    KurulusBilgisi? kurulus,
  }) async {
    try {
      await hatayiCevirerek(
        () => _auth.signUp(
          email: eposta,
          password: sifre,
          data: {
            'rol': rol.name,
            'ad_soyad': adSoyad,
            if (kurulus != null) ...{
              'kurulus_adi': kurulus.ad,
              'vergi_no': kurulus.vergiNo,
              'sehir_id': kurulus.sehirId,
            },
          },
        ),
      );
    } on BeklenmeyenHata {
      // Tetikleyicinin hatası ayrıntısız gelir. En olası neden, bilginin başka hesapta kullanılmasıdır.
      throw const KuralHatasi(
        'Kayıt tamamlanamadı. Bu e-posta veya vergi numarasıyla bir hesap olabilir.',
      );
    }
  }

  /// Önce şu anki şifreyle yeniden giriş yapılır, açık kalmış telefonu alan biri şifreyi değiştiremez.
  /// Kullanıcı aynı kaldığı için ekranlar sıfırlanmaz.
  Future<void> sifreDegistir({required String simdiki, required String yeni}) =>
      hatayiCevirerek(() async {
        try {
          await _auth.signInWithPassword(
            email: _auth.currentUser!.email,
            password: simdiki,
          );
        } on AuthException catch (hata) {
          if (hata.code != 'invalid_credentials') rethrow;
          throw const KuralHatasi('Şu anki şifreniz yanlış.');
        }
        await _auth.updateUser(UserAttributes(password: yeni));
      });

  Future<void> cikisYap() async {
    try {
      await _auth.signOut();
    } on Exception {
      // Cihazdaki oturum istekten önce silinir. İnternet yokken de çıkış yapılmış sayılır.
      if (_auth.currentSession != null) rethrow;
    }
  }
}
