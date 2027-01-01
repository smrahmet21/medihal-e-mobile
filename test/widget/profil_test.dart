import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/sehir.dart';
import 'package:medihale_mobil/widgets/uygulama_iskeleti.dart';

import '../destek/dokuman.dart';
import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() => sahte = Sahte());

  Future<void> ac(WidgetTester tester, Rol rol, String adres) async {
    sahte
      ..auth.kullaniciId = '${rol.name}@ornek.test'
      ..hesap(rol);
    await sahte.ac(tester);
    await tester.git(adres);
  }

  final sehirAlani = find.byType(DropdownButtonFormField<int>);

  group('E11 Profil', () {
    const menuler = {
      Rol.kurum: ['Profili düzenle', 'Firmalar', 'Ayarlar'],
      Rol.firma: [
        'Profili düzenle',
        'Firma sayfamı gör',
        'Ürünlerim',
        'Takip ettiklerim',
        'Firmalar',
        'Ayarlar',
      ],
      Rol.yonetici: [
        'Profili düzenle',
        'Firmalar',
        'Roller ve yetkiler',
        'Kategoriler',
        'Raporlar',
        'İşlem kayıtları',
        'Ayarlar',
      ],
      Rol.denetci: [
        'Profili düzenle',
        'Firmalar',
        'İşlem kayıtları',
        'Ayarlar',
      ],
    };

    List<String> menu(WidgetTester tester) => [
      for (final oge in tester.widgetList<ListTile>(find.byType(ListTile)))
        (oge.title! as Text).data!,
    ];

    menuler.forEach((rol, beklenen) {
      testWidgets('${rol.ad} menüsünde yalnızca kendi ekranları vardır', (
        tester,
      ) async {
        tester.ekranBoyutu(const Size(400, 1600));
        await ac(tester, rol, '/profil');
        expect(menu(tester), beklenen);
        expect(find.byType(BildirimZili), findsOneWidget);
      });
    });

    testWidgets('G22 yetkisi kapatılan ekran menüden düşer', (tester) async {
      tester.ekranBoyutu(const Size(400, 1600));
      await ac(tester, Rol.firma, '/profil');
      sahte.hesap(
        Rol.firma,
        yetkiler: rolYetkileri()[Rol.firma]!.difference({'urun.yaz'}),
      );
      await tester.onPlanaGel();
      expect(menu(tester), isNot(contains('Ürünlerim')));
      expect(menu(tester), contains('Takip ettiklerim'));
    });

    testWidgets(
      'kurum ve firma kuruluş bilgisini, diğerleri yalnızca kendini görür',
      (tester) async {
        await ac(tester, Rol.firma, '/profil');
        for (final metin in [
          'Firma adı',
          'Işık Medikal',
          'İstanbul',
          'firma@ornek.test',
          'Eklenmedi',
          'Vergi numarası',
          '1234567890',
        ]) {
          expect(find.text(metin), findsOneWidget, reason: metin);
        }
      },
    );

    testWidgets('denetçide kuruluş, şehir ve vergi numarası yazmaz', (
      tester,
    ) async {
      await ac(tester, Rol.denetci, '/profil');
      expect(find.text('denetci@ornek.test'), findsOneWidget);
      for (final etiket in [
        'Kurum adı',
        'Firma adı',
        'Şehir',
        'Vergi numarası',
      ]) {
        expect(find.text(etiket), findsNothing, reason: etiket);
      }
    });

    testWidgets('firma kendi sayfasını herkesin gördüğü gibi açar', (
      tester,
    ) async {
      sahte.firma.koy('Işık Medikal', urunler: {'Maske': cerrahi});
      await ac(tester, Rol.firma, '/profil');
      await tester.bas(find.text('Firma sayfamı gör'));
      expect(find.widgetWithText(AppBar, 'Firma Detayı'), findsOneWidget);
      expect(find.text('Maske'), findsOneWidget);
      expect(find.text('1234567890'), findsNothing);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte
        ..auth.kullaniciId = 'a'
        ..hesap(Rol.kurum);
      await sahte.ac(tester);
      sahte.profil.hata = const BaglantiHatasi();
      // Ana sayfa profili okumuştu, yenilenmezse eldeki veri görünürdü.
      await tester.asagiCek();
      await tester.git('/profil');
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.profil.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.text('Şehir Hastanesi'), findsOneWidget);
    });
  });

  group('E12 Profil Düzenle', () {
    for (final (rol, sehir, adres, tanitim) in const [
      (Rol.kurum, true, true, true),
      (Rol.firma, true, false, true),
      (Rol.denetci, false, false, false),
      (Rol.yonetici, false, false, false),
    ]) {
      testWidgets('${rol.ad} kendine uygun alanları görür', (tester) async {
        await ac(tester, rol, '/profil/duzenle');
        expect(alan('Ad soyad'), findsOneWidget);
        expect(alan('Telefon'), findsOneWidget);
        expect(sehirAlani, sehir ? findsOneWidget : findsNothing);
        expect(alan('Adres'), adres ? findsOneWidget : findsNothing);
        expect(alan('Tanıtım'), tanitim ? findsOneWidget : findsNothing);
      });
    }

    testWidgets('G21 onaylanan bilgiler yazı olarak görünür, düzenlenemez', (
      tester,
    ) async {
      await ac(tester, Rol.kurum, '/profil/duzenle');
      for (final metin in [
        'Şehir Hastanesi',
        '1234567890',
        'kurum@ornek.test',
        'Kurum',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
        expect(find.widgetWithText(TextFormField, metin), findsNothing);
      }
      expect(
        find.text('Bu bilgiler onaylandığı için değiştirilemez.'),
        findsOneWidget,
      );
    });

    testWidgets('kurum bilgileri dolu açılır, kaydedilince profilde görünür', (
      tester,
    ) async {
      sahte.profil
        ..telefon = '0312 000 00 00'
        ..adres = 'Eski adres'
        ..tanitim = 'Eski tanıtım';
      await ac(tester, Rol.kurum, '/profil');
      await tester.bas(find.text('Profili düzenle'));
      expect(find.text('0312 000 00 00'), findsOneWidget);
      expect(find.text('Eski tanıtım'), findsOneWidget);

      await tester.yaz('Ad soyad', ' Ayşe Yılmaz ');
      await tester.yaz('Telefon', '+90 312 111 11 11');
      await tester.bas(sehirAlani);
      await tester.tap(find.text('Ankara').last);
      await tester.pumpAndSettle();
      await tester.yaz('Adres', ' Yeni adres ');
      await tester.bas(find.text('Profili kaydet'));

      expect(find.text('Profiliniz kaydedildi.'), findsOneWidget);
      expect(find.text('Ayşe Yılmaz'), findsOneWidget);
      expect(find.text('+90 312 111 11 11'), findsOneWidget);
      expect(find.text('Ankara'), findsOneWidget);
      expect(
        (sahte.profil.adres, sahte.profil.tanitim),
        ('Yeni adres', 'Eski tanıtım'),
      );
    });

    testWidgets('silinen telefon boş metin değil, yok olarak kaydedilir', (
      tester,
    ) async {
      sahte.profil.telefon = '0312 000 00 00';
      await ac(tester, Rol.denetci, '/profil/duzenle');
      await tester.yaz('Telefon', '  ');
      await tester.bas(find.text('Profili kaydet'));
      expect(sahte.profil.telefon, isNull);
    });

    testWidgets('sınır dışı değerler gönderilmez', (tester) async {
      await ac(tester, Rol.kurum, '/profil/duzenle');
      await tester.yaz('Ad soyad', 'A');
      await tester.yaz('Telefon', '123');
      await tester.yaz('Adres', 'a' * 301);
      await tester.yaz('Tanıtım', 'a' * 1001);
      await tester.bas(find.text('Profili kaydet'));
      for (final hata in [
        'Ad soyad 2 ile 120 karakter arasında olmalı.',
        'Telefon 10 ile 20 karakter arasında olmalı; rakam, boşluk ve + içerebilir.',
        'Adres en çok 300 karakter olabilir.',
        'Tanıtım en çok 1000 karakter olabilir.',
      ]) {
        expect(find.text(hata), findsOneWidget, reason: hata);
      }
      expect(sahte.profil.adSoyad, 'Deneme Kişisi');
    });

    testWidgets('kurum bilgisi kaydedilemezse hangisi olduğu yazar', (
      tester,
    ) async {
      sahte.profil.kurulusHatasi = const BaglantiHatasi();
      await ac(tester, Rol.kurum, '/profil/duzenle');
      await tester.yaz('Ad soyad', 'Ayşe Yılmaz');
      await tester.yaz('Adres', 'Yeni adres');
      await tester.bas(find.text('Profili kaydet'));
      expect(
        find.textContaining(
          'Ad soyad ve telefon kaydedildi, kurum bilgileri kaydedilemedi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Yeni adres'), findsOneWidget);

      sahte.profil.kurulusHatasi = null;
      await tester.bas(find.text('Profili kaydet'));
      expect(sahte.profil.adres, 'Yeni adres');
    });

    testWidgets('profil kaydedilemezse kuruluş bilgisi de gönderilmez', (
      tester,
    ) async {
      sahte.profil
        ..profilHatasi = const YetkiHatasi()
        ..tanitim = 'Eski tanıtım';
      await ac(tester, Rol.firma, '/profil/duzenle');
      await tester.yaz('Tanıtım', 'Yeni tanıtım');
      await tester.bas(find.text('Profili kaydet'));
      expect(find.text(const YetkiHatasi().mesaj), findsOneWidget);
      expect(sahte.profil.tanitim, 'Eski tanıtım');
    });
  });

  group('E13 Ayarlar', () {
    Finder tercih(String ad) => find.widgetWithText(SwitchListTile, ad);
    bool acikMi(WidgetTester tester, String ad) =>
        tester.widget<SwitchListTile>(tercih(ad)).value;

    for (final (rol, beklenen) in const [
      (Rol.firma, ['Yeni ihaleler', 'İhale sonuçları', 'Sorular']),
      (Rol.kurum, ['Sorular']),
      (Rol.denetci, <String>[]),
      (Rol.yonetici, <String>[]),
    ]) {
      testWidgets('${rol.ad} yalnızca alabileceği bildirimleri görür', (
        tester,
      ) async {
        await ac(tester, rol, '/ayarlar');
        expect([
          for (final dugme in tester.widgetList<SwitchListTile>(
            find.byType(SwitchListTile),
          ))
            (dugme.title! as Text).data,
        ], beklenen);
        expect(find.textContaining('kapatılamaz'), findsOneWidget);
      });
    }

    testWidgets('tercih hemen değişir, kaydedilirken düğme kapalıdır', (
      tester,
    ) async {
      final bekleyen = sahte.profil.bekleyen = Completer<void>();
      await ac(tester, Rol.firma, '/ayarlar');
      await tester.tap(tercih('Sorular'));
      await tester.pump();
      expect(acikMi(tester, 'Sorular'), isFalse);
      expect(
        tester.widget<SwitchListTile>(tercih('Sorular')).onChanged,
        isNull,
      );

      bekleyen.complete();
      await tester.pumpAndSettle();
      expect(sahte.profil.tercihler.soru, isFalse);
      expect(sahte.profil.tercihler.yeniIhale, isTrue);
      expect(
        tester.widget<SwitchListTile>(tercih('Sorular')).onChanged,
        isNotNull,
      );
    });

    testWidgets('kaydedilemeyen tercih eski haline döner ve mesaj çıkar', (
      tester,
    ) async {
      sahte.profil.tercihHatasi = const BaglantiHatasi();
      await ac(tester, Rol.firma, '/ayarlar');
      await tester.bas(tercih('Yeni ihaleler'));
      expect(acikMi(tester, 'Yeni ihaleler'), isTrue);
      expect(
        find.textContaining('Tercih kaydedilemedi. Bağlantı kurulamadı.'),
        findsOneWidget,
      );
    });

    testWidgets('tercihler okunamasa da çıkış yapılabilir', (tester) async {
      sahte
        ..auth.kullaniciId = 'a'
        ..hesap(Rol.firma);
      await sahte.ac(tester);
      sahte.profil.hata = const BaglantiHatasi();
      await tester.git('/ayarlar');
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(find.text('Çıkış yap'), findsOneWidget);
      expect(find.text('geliştirme'), findsOneWidget);
    });

    testWidgets('F02 çıkış onay ister, vazgeçince oturum sürer', (
      tester,
    ) async {
      await ac(tester, Rol.kurum, '/ayarlar');
      await tester.bas(find.text('Çıkış yap'));
      await tester.bas(find.text('Vazgeç'));
      expect(sahte.auth.kullaniciId, isNotNull);

      await sahte.cikisYap(tester);
      expect(sahte.auth.kullaniciId, isNull);
      expect(alan('E-posta'), findsOneWidget);
    });
  });

  group('E14 Şifre Değiştir', () {
    Future<void> doldur(
      WidgetTester tester, {
      String simdiki = 'eski şifrem',
      String yeni = 'yeni şifrem',
      String? tekrar,
    }) async {
      await ac(tester, Rol.firma, '/ayarlar');
      await tester.bas(find.text('Şifre değiştir'));
      await tester.yaz('Şu anki şifre', simdiki);
      await tester.yaz('Yeni şifre', yeni);
      await tester.yaz('Yeni şifre tekrar', tekrar ?? yeni);
      await tester.bas(anaDugme);
    }

    testWidgets('F04 doğru bilgilerle değişir, Ayarlar ekranına dönülür', (
      tester,
    ) async {
      await doldur(tester);
      expect(sahte.auth.sifreler.single, (
        simdiki: 'eski şifrem',
        yeni: 'yeni şifrem',
      ));
      expect(find.text('Şifreniz değişti.'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Ayarlar'), findsOneWidget);
    });

    testWidgets('şu anki şifre yanlışsa kullanıcı formda kalır', (
      tester,
    ) async {
      sahte.auth.hata = const KuralHatasi('Şu anki şifreniz yanlış.');
      await doldur(tester);
      expect(find.text('Şu anki şifreniz yanlış.'), findsOneWidget);
      expect(alan('Şu anki şifre'), findsOneWidget);
    });

    for (final (ad, simdiki, yeni, tekrar, hata) in const [
      ('boş şu anki', '', 'yeni şifrem', null, 'Şu anki şifrenizi yazın.'),
      ('7 karakter', 'eski', '1234567', null, 'Şifre en az 8 karakter olmalı.'),
      (
        'aynı şifre',
        'eski şifrem',
        'eski şifrem',
        null,
        'Yeni şifre eskisinden farklı olmalı.',
      ),
      (
        'farklı tekrar',
        'eski şifrem',
        'yeni şifrem',
        'başka şifre',
        'İki şifre aynı değil.',
      ),
    ]) {
      testWidgets('$ad gönderilmez', (tester) async {
        await doldur(tester, simdiki: simdiki, yeni: yeni, tekrar: tekrar);
        expect(find.text(hata), findsOneWidget);
        expect(sahte.auth.sifreler, isEmpty);
      });
    }
  });

  testWidgets('çıkıştan sonra başka hesap öncekinin verisini görmez', (
    tester,
  ) async {
    sahte
      ..profil.adSoyad = 'Birinci Kişi'
      ..urun.koy('Birincinin ürünü')
      ..urun.koy('İkincinin ürünü', firmaId: 'firma-2');
    await ac(tester, Rol.firma, '/profil');
    expect(find.text('Birinci Kişi'), findsOneWidget);
    await tester.bas(find.text('Ürünlerim'));
    expect(find.text('Birincinin ürünü'), findsOneWidget);
    await tester.git('/ayarlar');
    await sahte.cikisYap(tester);

    sahte
      ..hesap(Rol.firma, kurulusId: 'firma-2')
      ..profil.adSoyad = 'İkinci Kişi';
    await tester.yaz('E-posta', 'firma2@ornek.test');
    await tester.yaz('Şifre', 'deneme şifresi');
    await tester.bas(anaDugme);
    await tester.bas(find.text('Profil'));
    expect(find.text('İkinci Kişi'), findsOneWidget);
    expect(find.text('Birinci Kişi'), findsNothing);
    await tester.bas(find.text('Ürünlerim'));
    expect(find.text('İkincinin ürünü'), findsOneWidget);
    expect(find.text('Birincinin ürünü'), findsNothing);
  });

  for (final rol in Rol.values) {
    ekranKurallari('E11 Profil, ${rol.ad}', (tester) async {
      sahte.profil
        ..adSoyad = 'Çok Uzun Bir Ad Soyad Örneği ' * 3
        ..sehir = const Sehir(id: 3, ad: 'Afyonkarahisar');
      await ac(tester, rol, '/profil');
    });
  }

  ekranKurallari('E12 Profil Düzenle, hatalı', (tester) async {
    await ac(tester, Rol.kurum, '/profil/duzenle');
    await tester.yaz('Ad soyad', '');
    await tester.yaz('Telefon', '123');
    await tester.yaz('Adres', 'Uzun adres. ' * 30);
    await tester.bas(find.text('Profili kaydet'));
  });

  ekranKurallari(
    'E13 Ayarlar, firma',
    (tester) => ac(tester, Rol.firma, '/ayarlar'),
  );

  ekranKurallari(
    'E13 Ayarlar, denetçi',
    (tester) => ac(tester, Rol.denetci, '/ayarlar'),
  );

  ekranKurallari('E14 Şifre Değiştir, hatalı', (tester) async {
    await ac(tester, Rol.firma, '/ayarlar/sifre');
    await tester.yaz('Yeni şifre tekrar', 'farklı');
    await tester.bas(anaDugme);
  });
}
