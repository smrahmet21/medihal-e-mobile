import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/rol.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() => sahte = Sahte());

  group('E01 Giriş', () {
    Future<void> doldur(WidgetTester tester) async {
      await tester.yaz('E-posta', ' kurum1@ornek.test ');
      await tester.yaz('Şifre', 'deneme şifresi');
    }

    testWidgets('boş form gönderilmez', (tester) async {
      await sahte.ac(tester);
      await tester.bas(anaDugme);
      expect(find.textContaining('Geçerli bir e-posta yazın'), findsOneWidget);
      expect(find.text('Şifrenizi yazın.'), findsOneWidget);
      expect(sahte.auth.girisler, isEmpty);
    });

    testWidgets('geçersiz e-posta gönderilmez', (tester) async {
      await sahte.ac(tester);
      await tester.yaz('E-posta', 'kurum1');
      await tester.yaz('Şifre', 'deneme şifresi');
      await tester.bas(anaDugme);
      expect(find.textContaining('Geçerli bir e-posta yazın'), findsOneWidget);
      expect(sahte.auth.girisler, isEmpty);
    });

    testWidgets('yanlış şifrede tek mesaj görünür, yazılanlar kalır', (
      tester,
    ) async {
      sahte.auth.hata = const KuralHatasi('E-posta veya şifre yanlış.');
      await sahte.ac(tester);
      await doldur(tester);
      await tester.bas(anaDugme);
      expect(find.text('E-posta veya şifre yanlış.'), findsOneWidget);
      expect(find.text(' kurum1@ornek.test '), findsOneWidget);
    });

    testWidgets('gönderirken düğme kapalıdır', (tester) async {
      final bekleyen = sahte.auth.bekleyen = Completer<void>();
      await sahte.ac(tester);
      await doldur(tester);
      await tester.tap(anaDugme);
      await tester.pump();
      expect(tester.widget<FilledButton>(anaDugme).enabled, isFalse);
      await tester.tap(anaDugme, warnIfMissed: false);
      expect(sahte.auth.girisler, hasLength(1));

      bekleyen.complete();
      await tester.pumpAndSettle();
      expect(find.text('Ana Sayfa'), findsWidgets);
    });

    testWidgets('e-postanın boşluğu silinir, şifre olduğu gibi gider', (
      tester,
    ) async {
      await sahte.ac(tester);
      await tester.yaz('E-posta', ' kurum1@ornek.test ');
      await tester.yaz('Şifre', ' boşluklu ');
      await tester.bas(anaDugme);
      expect(sahte.auth.girisler.single, (
        eposta: 'kurum1@ornek.test',
        sifre: ' boşluklu ',
      ));
    });

    testWidgets('giriş olup profil okunamazsa hata görünür, yeniden denenir', (
      tester,
    ) async {
      sahte.profil.hata = const BaglantiHatasi();
      await sahte.ac(tester);
      await doldur(tester);
      await tester.bas(anaDugme);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);

      sahte.profil.hata = null;
      await tester.bas(anaDugme);
      expect(find.text('Ana Sayfa'), findsWidgets);
    });

    testWidgets('şifre gizlidir, düğmeyle gösterilir', (tester) async {
      await sahte.ac(tester);
      bool gizli() => tester
          .widget<EditableText>(
            find.descendant(
              of: alan('Şifre'),
              matching: find.byType(EditableText),
            ),
          )
          .obscureText;
      expect(gizli(), isTrue);
      await tester.tap(find.byTooltip('Şifreyi göster'));
      await tester.pump();
      expect(gizli(), isFalse);
    });
  });

  group('E02 Kayıt', () {
    Future<void> ac(WidgetTester tester) async {
      await sahte.ac(tester);
      await tester.bas(find.textContaining('Kayıt olun'));
    }

    Future<void> sec(WidgetTester tester, Rol tur) =>
        tester.bas(find.widgetWithText(RadioListTile<Rol>, tur.ad));

    Future<void> ortakAlanlar(WidgetTester tester) async {
      await tester.yaz('Ad soyad', 'Ayşe Yılmaz');
      await tester.yaz('E-posta', 'ayse@ornek.test');
      await tester.yaz('Şifre', 'uzun bir şifre');
      await tester.yaz('Şifre tekrar', 'uzun bir şifre');
    }

    testWidgets('G21 yönetici seçeneği yoktur', (tester) async {
      await ac(tester);
      expect(find.byType(RadioListTile<Rol>), findsNWidgets(3));
      expect(
        find.widgetWithText(RadioListTile<Rol>, Rol.yonetici.ad),
        findsNothing,
      );
    });

    testWidgets('alanlar hesap türüne göre değişir', (tester) async {
      await ac(tester);
      final sehir = find.byType(DropdownButtonFormField<int>);

      await sec(tester, Rol.kurum);
      expect(alan('Kurum adı'), findsOneWidget);
      expect(alan('Vergi numarası'), findsOneWidget);
      expect(sehir, findsOneWidget);

      await sec(tester, Rol.firma);
      expect(alan('Firma adı'), findsOneWidget);
      expect(alan('Kurum adı'), findsNothing);

      await sec(tester, Rol.denetci);
      expect(alan('Firma adı'), findsNothing);
      expect(alan('Vergi numarası'), findsNothing);
      expect(sehir, findsNothing);
    });

    testWidgets('boş form gönderilmez, her alan kendi hatasını gösterir', (
      tester,
    ) async {
      await ac(tester);
      await sec(tester, Rol.firma);
      await tester.bas(anaDugme);
      for (final hata in [
        'Ad soyad 2 ile 120 karakter arasında olmalı.',
        'Firma adı 2 ile 120 karakter arasında olmalı.',
        'Vergi numarası 10 rakam olmalı.',
        'Listeden bir şehir seçin.',
        'Şifre en az 8 karakter olmalı.',
      ]) {
        expect(find.text(hata), findsOneWidget, reason: hata);
      }
      expect(sahte.auth.kayitlar, isEmpty);
    });

    testWidgets('hesap türü seçilmeden gönderilmez', (tester) async {
      await ac(tester);
      await ortakAlanlar(tester);
      await tester.bas(anaDugme);
      expect(find.text('Hesap türünü seçin.'), findsOneWidget);
      expect(sahte.auth.kayitlar, isEmpty);
    });

    testWidgets('iki şifre aynı olmalıdır', (tester) async {
      await ac(tester);
      await sec(tester, Rol.denetci);
      await ortakAlanlar(tester);
      await tester.yaz('Şifre tekrar', 'başka bir şifre');
      await tester.bas(anaDugme);
      expect(find.text('İki şifre aynı değil.'), findsOneWidget);
      expect(sahte.auth.kayitlar, isEmpty);
    });

    testWidgets('G20 firma kaydı Hesap Durumu ekranına götürür', (
      tester,
    ) async {
      sahte.hesap(Rol.firma, durum: HesapDurumu.beklemede);
      await ac(tester);
      await sec(tester, Rol.firma);
      await ortakAlanlar(tester);
      await tester.yaz('Firma adı', ' Medikal A.Ş. ');
      await tester.yaz('Vergi numarası', '1234567890');
      await tester.bas(find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.text('İstanbul').last);
      await tester.pumpAndSettle();
      await tester.bas(anaDugme);

      expect(sahte.auth.kayitlar.single, (
        rol: Rol.firma,
        adSoyad: 'Ayşe Yılmaz',
        kurulus: (ad: 'Medikal A.Ş.', vergiNo: '1234567890', sehirId: 34),
      ));
      expect(find.text('Hesabınız yönetici onayı bekliyor.'), findsOneWidget);
    });

    testWidgets('denetçi kaydında kuruluş bilgisi gönderilmez', (tester) async {
      sahte.hesap(Rol.denetci, durum: HesapDurumu.beklemede);
      await ac(tester);
      // Önce firma seçip doldurmak denetçi kaydına iz bırakmamalı.
      await sec(tester, Rol.firma);
      await tester.yaz('Firma adı', 'Medikal A.Ş.');
      await sec(tester, Rol.denetci);
      await ortakAlanlar(tester);
      await tester.bas(anaDugme);
      expect(sahte.auth.kayitlar.single.kurulus, isNull);
    });

    testWidgets('şehirler okunamazsa form kapanmaz, yeniden denenir', (
      tester,
    ) async {
      sahte.katalog.hata = const BaglantiHatasi();
      await ac(tester);
      await sec(tester, Rol.kurum);
      await tester.yaz('Kurum adı', 'Şehir Hastanesi');
      sahte.katalog.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.byType(DropdownButtonFormField<int>), findsOneWidget);
      expect(find.text('Şehir Hastanesi'), findsOneWidget);
    });
  });

  group('E03 Hesap Durumu', () {
    testWidgets('onay gelince Yenile ana sayfayı açar', (tester) async {
      sahte
        ..auth.kullaniciId = 'a'
        ..hesap(Rol.firma, durum: HesapDurumu.beklemede);
      await sahte.ac(tester);
      await tester.bas(find.text('Yenile'));
      expect(find.text('Hesabınız henüz onaylanmadı.'), findsOneWidget);

      sahte.hesap(Rol.firma);
      await tester.bas(find.text('Yenile'));
      expect(find.text('Tekliflerim'), findsOneWidget);
    });

    testWidgets('yenilerken bağlantı koparsa hata görünür', (tester) async {
      sahte
        ..auth.kullaniciId = 'a'
        ..hesap(Rol.firma, durum: HesapDurumu.beklemede);
      await sahte.ac(tester);
      sahte.profil.hata = const BaglantiHatasi();
      await tester.bas(find.text('Yenile'));
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(find.text('Hesabınız yönetici onayı bekliyor.'), findsOneWidget);
    });

    testWidgets('askıdaki hesap nedenini görür ve çıkış yapabilir', (
      tester,
    ) async {
      sahte
        ..auth.kullaniciId = 'a'
        ..hesap(Rol.firma, durum: HesapDurumu.askida, not: 'Belge eksik.');
      await sahte.ac(tester);
      expect(find.text('Hesabınız askıya alındı.'), findsOneWidget);
      expect(find.text('Neden: Belge eksik.'), findsOneWidget);
      expect(find.text('Yenile'), findsNothing);

      await tester.bas(find.text('Çıkış yap'));
      expect(alan('E-posta'), findsOneWidget);
    });
  });

  testWidgets('K4 klavye açıkken gönder düğmesine ulaşılır', (tester) async {
    tester.darEkran();
    await sahte.ac(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    await tester.ensureVisible(anaDugme);
    await tester.pumpAndSettle();
    expect(tester.getRect(anaDugme).bottom, lessThanOrEqualTo(340));
  });

  // Hata metinleri de yer kapladığı için ekranlar en kalabalık halleriyle denenir.
  ekranKurallari('E01 Giriş', (tester) async {
    sahte.auth.hata = const KuralHatasi('E-posta veya şifre yanlış.');
    await sahte.ac(tester);
    await tester.yaz('E-posta', 'kurum1@ornek.test');
    await tester.yaz('Şifre', 'deneme şifresi');
    await tester.bas(anaDugme);
  });

  ekranKurallari('E02 Kayıt', (tester) async {
    await sahte.ac(tester);
    await tester.bas(find.textContaining('Kayıt olun'));
    await tester.bas(find.widgetWithText(RadioListTile<Rol>, Rol.kurum.ad));
    await tester.bas(anaDugme);
  });

  ekranKurallari('E03 Hesap Durumu, askıda', (tester) async {
    sahte
      ..auth.kullaniciId = 'a'
      ..hesap(
        Rol.firma,
        durum: HesapDurumu.askida,
        not: 'Uzun bir neden metni. ' * 12,
      );
    await sahte.ac(tester);
  });

  ekranKurallari('E03 Hesap Durumu, beklemede', (tester) async {
    sahte
      ..auth.kullaniciId = 'a'
      ..hesap(Rol.firma, durum: HesapDurumu.beklemede);
    await sahte.ac(tester);
  });
}
