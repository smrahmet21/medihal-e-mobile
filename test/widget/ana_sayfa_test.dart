import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/widgets/ihale_karti.dart';
import 'package:medihale_mobil/widgets/sayi_karti.dart';
import 'package:medihale_mobil/widgets/suzgec_alani.dart';

import '../destek/dokuman.dart' as dokuman;
import '../destek/ekran.dart';
import '../destek/sahte.dart';

/// Kartlar ekrandaki sırasıyla: başlık, sayının geldiği alan, açılan ekran ve seçili gelen süzgeç.
const _kartlar =
    <Rol, List<({String baslik, String alan, String ekran, String? suzgec})>>{
      Rol.kurum: [
        (
          baslik: 'Sonuç bekleyen ihale',
          alan: 'sonuc_bekleyen',
          ekran: 'İhalelerim',
          suzgec: 'Kapalı',
        ),
        (
          baslik: 'Yanıtsız soru',
          alan: 'yanitsiz_soru',
          ekran: 'İhalelerim',
          suzgec: 'Açık',
        ),
        (
          baslik: 'Açık ihale',
          alan: 'acik_ihale',
          ekran: 'İhalelerim',
          suzgec: 'Açık',
        ),
        (
          baslik: 'Yakında açılacak ihale',
          alan: 'yakinda',
          ekran: 'İhalelerim',
          suzgec: 'Yakında',
        ),
      ],
      Rol.firma: [
        (
          baslik: 'Teklif verebileceğiniz ihale',
          alan: 'alanimda_acik',
          ekran: 'İhaleler',
          suzgec: 'Açık',
        ),
        (
          baslik: 'Bekleyen teklif',
          alan: 'bekleyen_teklif',
          ekran: 'Tekliflerim',
          suzgec: 'Bekleyen',
        ),
        (
          baslik: 'Kazanan teklif',
          alan: 'kazanilan',
          ekran: 'Tekliflerim',
          suzgec: 'Kazanan',
        ),
        (
          baslik: 'Takip ettiğiniz, son 3 gün',
          alan: 'takip_son_3_gun',
          ekran: 'Takip ettiklerim',
          suzgec: null,
        ),
      ],
      Rol.yonetici: [
        (
          baslik: 'Onay bekleyen hesap',
          alan: 'onay_bekleyen',
          ekran: 'Kullanıcılar',
          suzgec: 'Onay bekleyen',
        ),
        (
          baslik: 'Kurum',
          alan: 'kurum_sayisi',
          ekran: 'Kullanıcılar',
          suzgec: 'Onaylı, Kurum',
        ),
        (
          baslik: 'Firma',
          alan: 'firma_sayisi',
          ekran: 'Kullanıcılar',
          suzgec: 'Onaylı, Firma',
        ),
        (
          baslik: 'Açık ihale',
          alan: 'acik_ihale',
          ekran: 'İhaleler',
          suzgec: 'Açık',
        ),
      ],
      Rol.denetci: [
        (
          baslik: 'Açık ihale',
          alan: 'acik_ihale',
          ekran: 'İhaleler',
          suzgec: 'Açık',
        ),
        (
          baslik: 'Son 30 günde kapanan ihale',
          alan: 'son_30_gunde_kapanan',
          ekran: 'İhaleler',
          suzgec: 'Kapalı',
        ),
        (
          baslik: 'Sonuç bekleyen ihale',
          alan: 'sonuc_bekleyen',
          ekran: 'İhaleler',
          suzgec: 'Kapalı',
        ),
        (
          baslik: 'Bugünkü işlem kaydı',
          alan: 'bugunku_kayit',
          ekran: 'İşlem Kayıtları',
          suzgec: null,
        ),
      ],
    };

void main() {
  late Sahte sahte;
  setUp(() => sahte = Sahte());

  Future<void> ac(WidgetTester tester, Rol rol, {Set<String>? yetkiler}) async {
    sahte
      ..auth.kullaniciId = 'kisi'
      ..hesap(rol, yetkiler: yetkiler);
    await sahte.ac(tester);
  }

  Finder baslik(String ad) => find.widgetWithText(AppBar, ad);
  Finder sayi(String ad) => find.widgetWithText(SayiKarti, ad);
  Finder ihale(String ad) => find.widgetWithText(IhaleKarti, ad);
  Finder kisayol(String ad) => find.widgetWithText(OutlinedButton, ad);

  List<String> ihaleler(WidgetTester tester) => [
    for (final kart in tester.widgetList<IhaleKarti>(find.byType(IhaleKarti)))
      kart.ihale.baslik,
  ];

  List<String> kisayollar(WidgetTester tester) => [
    for (final dugme in find.byType(OutlinedButton).evaluate())
      tester
          .widget<Text>(
            find.descendant(
              of: find.byElementPredicate((e) => e == dugme),
              matching: find.byType(Text),
            ),
          )
          .data!,
  ];

  /// Açık ekranda seçili gelen sekme ve süzgeç.
  String? suzgec(WidgetTester tester) {
    final seciliDurum = tester
        .widgetList<SuzgecAlani<IhaleDurumu>>(
          find.byType(SuzgecAlani<IhaleDurumu>),
        )
        .firstOrNull;
    if (seciliDurum != null) return seciliDurum.secili?.ad ?? 'Hepsi';

    if (find.byType(TabBar).evaluate().isEmpty) return null;
    final cubuk = find.byType(TabBar);
    final sira = DefaultTabController.of(tester.element(cubuk)).index;
    final sekme = tester.widget<TabBar>(cubuk).tabs[sira] as Tab;
    final rol = tester
        .widgetList<SuzgecAlani<Rol>>(find.byType(SuzgecAlani<Rol>))
        .firstOrNull
        ?.secili;
    return [sekme.text!.split(' (').first, ?rol?.ad].join(', ');
  }

  for (final rol in Rol.values) {
    group('E04 ${rol.ad}', () {
      final kartlar = _kartlar[rol]!;

      testWidgets('sayılar doğru alandan, doğru başlıkla görünür', (
        tester,
      ) async {
        expect(
          {for (final kart in kartlar) kart.alan},
          dokuman.ozetAlanlari()[rol],
          reason: 'her alanın bir kartı vardır',
        );
        sahte.rapor.sayilar = {
          for (final (sira, kart) in kartlar.indexed)
            kart.alan: 1000 * (sira + 1),
        };
        await ac(tester, rol);
        expect(
          [
            for (final kart in tester.widgetList<SayiKarti>(
              find.byType(SayiKarti),
            ))
              (kart.baslik, kart.deger),
          ],
          [
            for (final (sira, kart) in kartlar.indexed)
              (kart.baslik, '${sira + 1}.000'),
          ],
        );
      });

      for (final kart in kartlar) {
        testWidgets('"${kart.baslik}" kartı ${kart.ekran} ekranını açar', (
          tester,
        ) async {
          await ac(tester, rol);
          await tester.bas(sayi(kart.baslik));
          expect(baslik(kart.ekran), findsOneWidget);
          expect(suzgec(tester), kart.suzgec);
        });
      }

      testWidgets('kısayollar docs/modules/dashboard ile aynıdır, açılır', (
        tester,
      ) async {
        sahte.urun.koy('Steril eldiven');
        await ac(tester, rol);
        final adlar = kisayollar(tester);
        expect(adlar, dokuman.kisayollar()[rol]);
        for (final ad in adlar) {
          await tester.bas(kisayol(ad));
          expect(baslik('Ana Sayfa'), findsNothing, reason: ad);
          await tester.geri();
          expect(baslik('Ana Sayfa'), findsOneWidget, reason: ad);
        }
      });
    });
  }

  group('kart sekme ekranına götürünce', () {
    testWidgets('aynı karta ikinci dokunuşta da süzgeç uygulanır', (
      tester,
    ) async {
      await ac(tester, Rol.kurum);
      await tester.bas(sayi('Sonuç bekleyen ihale'));
      await tester.bas(find.widgetWithText(Tab, 'Açık'));
      expect(suzgec(tester), 'Açık');

      await tester.bas(find.widgetWithText(NavigationDestination, 'Ana Sayfa'));
      await tester.bas(sayi('Sonuç bekleyen ihale'));
      expect(suzgec(tester), 'Kapalı');
    });

    testWidgets('alt çubuktan dönülünce ekran bırakıldığı gibidir', (
      tester,
    ) async {
      await ac(tester, Rol.firma);
      await tester.bas(sayi('Kazanan teklif'));
      await tester.bas(find.widgetWithText(Tab, 'Kazanamayan'));
      await tester.bas(find.widgetWithText(NavigationDestination, 'Profil'));
      await tester.bas(
        find.widgetWithText(NavigationDestination, 'Tekliflerim'),
      );
      expect(suzgec(tester), 'Kazanamayan');
    });

    testWidgets('ana sayfa sekmesi kaybolmaz', (tester) async {
      await ac(tester, Rol.yonetici);
      await tester.bas(sayi('Firma'));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      await tester.bas(find.widgetWithText(NavigationDestination, 'Ana Sayfa'));
      expect(baslik('Ana Sayfa'), findsOneWidget);
    });
  });

  group('üst kısım', () {
    for (final (rol, kurulus) in [
      (Rol.kurum, 'Şehir Hastanesi'),
      (Rol.firma, 'Işık Medikal'),
      (Rol.denetci, 'Denetçi'),
    ]) {
      testWidgets('${rol.ad}: ad ve $kurulus yazar', (tester) async {
        await ac(tester, rol);
        expect(find.text('Deneme Kişisi'), findsOneWidget);
        expect(find.text(kurulus), findsOneWidget);
      });
    }

    testWidgets('ilk kart yalnızca bekleyen iş varsa vurgulanır', (
      tester,
    ) async {
      bool vurgulu(String ad) => tester.widget<SayiKarti>(sayi(ad)).vurgulu;

      await ac(tester, Rol.kurum);
      expect(vurgulu('Sonuç bekleyen ihale'), isFalse);

      sahte.rapor.sayilar = {'sonuc_bekleyen': 1, 'yanitsiz_soru': 5};
      await tester.asagiCek();
      expect(vurgulu('Sonuç bekleyen ihale'), isTrue);
      expect(vurgulu('Yanıtsız soru'), isFalse);
    });

    testWidgets('denetçinin bekleyen işi yoktur, kartı vurgulanmaz', (
      tester,
    ) async {
      sahte.rapor.sayilar = {'acik_ihale': 4};
      await ac(tester, Rol.denetci);
      for (final kart in tester.widgetList<SayiKarti>(find.byType(SayiKarti))) {
        expect(kart.vurgulu, isFalse, reason: kart.baslik);
      }
    });
  });

  group('ihale listesi', () {
    setUp(() {
      sahte.ihale
        ..koy('Açık Eldiven')
        ..koy('Açık Makas', tur: makas, kurumId: 'kurum-2')
        ..koy('Açık Kit', kategori: laboratuvar, tur: biyokimyaKiti)
        ..koy('Kapalı Eldiven', durum: IhaleDurumu.kapali)
        ..koy('Gelecek Eldiven', durum: IhaleDurumu.yakinda)
        ..koy('İptal Eldiven', durum: IhaleDurumu.iptal);
    });

    testWidgets('kurum: önce sonuç bekleyen, sonra açık kendi ihaleleri', (
      tester,
    ) async {
      sahte.ihale.koy('Sonuçlanmış', durum: IhaleDurumu.kapali).sonucSecildi =
          true;
      tester.ekranBoyutu(const Size(400, 2400));
      await ac(tester, Rol.kurum);
      expect(ihaleler(tester), ['Kapalı Eldiven', 'Açık Eldiven', 'Açık Kit']);
      expect(
        find.descendant(
          of: ihale('Kapalı Eldiven'),
          matching: find.text('Sonuç bekliyor'),
        ),
        findsOneWidget,
      );
      expect(find.text('Sonuç bekliyor'), findsOneWidget);
    });

    testWidgets('G10 firma: ürünlerinin kategorisindeki açık ihaleler', (
      tester,
    ) async {
      sahte.urun.koy('Steril eldiven');
      tester.ekranBoyutu(const Size(400, 2400));
      await ac(tester, Rol.firma);
      expect(ihaleler(tester), ['Açık Eldiven', 'Açık Makas']);
    });

    for (final (rol, istek) in [
      (Rol.yonetici, 'sonAcilanlar'),
      (Rol.denetci, 'sonKapananlar'),
    ]) {
      testWidgets('${rol.ad}: $istek, en çok 5', (tester) async {
        for (var i = 0; i < 6; i++) {
          sahte.ihale.koy('Kapalı $i', durum: IhaleDurumu.kapali);
        }
        tester.ekranBoyutu(const Size(400, 2400));
        await ac(tester, rol);
        expect(sahte.ihale.kisaListe, istek);
        expect(ihaleler(tester), hasLength(5));
      });
    }

    testWidgets('karta dokununca ihale, Tümünü gör ile liste açılır', (
      tester,
    ) async {
      await ac(tester, Rol.denetci);
      await tester.bas(ihale('Kapalı Eldiven'));
      expect(baslik('İhale Detayı'), findsOneWidget);
      await tester.geri();

      await tester.bas(find.text('Tümünü gör'));
      expect(baslik('İhaleler'), findsOneWidget);
      expect(suzgec(tester), 'Kapalı');
    });

    testWidgets('yöneticinin Tümünü gör bağlantısı durum süzmez', (
      tester,
    ) async {
      await ac(tester, Rol.yonetici);
      await tester.bas(find.text('Tümünü gör'));
      expect(suzgec(tester), 'Hepsi');
    });
  });

  group('boş liste', () {
    for (final (rol, mesaj) in [
      (Rol.kurum, 'Sonuç bekleyen veya açık ihaleniz yok.'),
      (Rol.firma, 'Alanınızda açık ihale yok.'),
      (Rol.yonetici, 'Henüz ihale açılmadı.'),
      (Rol.denetci, 'Henüz kapanan ihale yok.'),
    ]) {
      testWidgets('K1 ${rol.ad}: "$mesaj"', (tester) async {
        sahte.urun.koy('Steril eldiven');
        await ac(tester, rol);
        expect(find.text(mesaj), findsOneWidget);
      });
    }

    testWidgets('G10 ürünü olmayan firma ürün eklemeye yönlendirilir', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester, Rol.firma);
      expect(
        find.text('Alanınızdaki ihaleleri görmek için ürün ekleyin.'),
        findsOneWidget,
      );
      expect(find.byType(IhaleKarti), findsNothing);
      expect(sahte.ihale.kisaListe, isNull);

      await tester.bas(kisayol('Ürün ekle'));
      expect(baslik('Ürün ekle'), findsOneWidget);
    });
  });

  group('K1 hata', () {
    testWidgets('sayılar okunamazsa liste ve kısayollar çalışır', (
      tester,
    ) async {
      sahte.rapor.ozetHatasi = const BaglantiHatasi();
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester, Rol.kurum);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(find.byType(SayiKarti), findsNothing);
      expect(ihale('Eldiven Alımı'), findsOneWidget);
      expect(kisayol('İhale aç'), findsOneWidget);

      sahte.rapor.ozetHatasi = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.byType(SayiKarti), findsNWidgets(4));
    });

    testWidgets('liste okunamazsa sayılar ve kısayollar çalışır', (
      tester,
    ) async {
      sahte.ihale
        ..koy('Eldiven Alımı')
        ..hata = const BaglantiHatasi();
      await ac(tester, Rol.yonetici);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(find.byType(SayiKarti), findsNWidgets(4));
      expect(kisayol('Raporlar'), findsOneWidget);

      sahte.ihale.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(ihale('Eldiven Alımı'), findsOneWidget);
    });
  });

  group('G22 kapatılan yetki', () {
    for (final (rol, yetki, kartlar, kisayollar) in [
      (Rol.kurum, Yetki.kazananSec, ['Sonuç bekleyen ihale'], <String>[]),
      (Rol.kurum, Yetki.soruYanitla, ['Yanıtsız soru'], <String>[]),
      (
        Rol.firma,
        Yetki.takipYaz,
        ['Takip ettiğiniz, son 3 gün'],
        ['Takip ettiklerim'],
      ),
      (Rol.firma, Yetki.firmaOku, <String>[], ['Firmalar']),
      (
        Rol.denetci,
        Yetki.kayitOku,
        ['Bugünkü işlem kaydı'],
        ['İşlem kayıtları'],
      ),
      (Rol.yonetici, Yetki.raporOku, <String>[], ['Raporlar']),
    ]) {
      testWidgets('${rol.ad}, $yetki: kartı ve kısayolu görünmez', (
        tester,
      ) async {
        sahte.urun.koy('Steril eldiven');
        await ac(
          tester,
          rol,
          yetkiler: {...dokuman.rolYetkileri()[rol]!}..remove(yetki),
        );
        for (final ad in kartlar) {
          expect(sayi(ad), findsNothing);
        }
        for (final ad in kisayollar) {
          expect(kisayol(ad), findsNothing);
        }
        expect(
          find.byType(SayiKarti),
          findsNWidgets(_kartlar[rol]!.length - kartlar.length),
        );
        expect(
          find.byType(OutlinedButton),
          findsNWidgets(dokuman.kisayollar()[rol]!.length - kisayollar.length),
        );
      });
    }

    testWidgets('ihale.oku kapalıysa liste hiç istenmez', (tester) async {
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester, Rol.yonetici, yetkiler: {Yetki.kullaniciYonet});
      expect(find.text('Son açılan ihaleler'), findsNothing);
      expect(sahte.ihale.kisaListe, isNull);
    });
  });

  group('yenilenme', () {
    testWidgets('aşağı çekince sayılar ve liste yeniden okunur', (
      tester,
    ) async {
      await ac(tester, Rol.kurum);
      sahte.ihale.koy('Yeni İhale');
      sahte.rapor.sayilar = {'acik_ihale': 1};
      await tester.asagiCek();
      expect(tester.widget<SayiKarti>(sayi('Açık ihale')).deger, '1');
      expect(ihale('Yeni İhale'), findsOneWidget);
    });

    testWidgets('ürün eklenince firmanın alanı ve listesi oluşur', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester, Rol.firma);
      final once = sahte.rapor.ozetOkunma;

      await tester.bas(kisayol('Ürün ekle'));
      await tester.yaz('Ürün adı', 'Steril eldiven');
      await tester.bas(find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.text('Cerrahi Malzeme').last);
      await tester.pumpAndSettle();
      await tester.yaz('Açıklama', 'Kutuda 50 çift.');
      await tester.bas(anaDugme);

      expect(baslik('Ana Sayfa'), findsOneWidget);
      expect(ihale('Eldiven Alımı'), findsOneWidget);
      expect(sahte.rapor.ozetOkunma, greaterThan(once));
    });

    testWidgets('iptal edilen ihale listeden ve sayıdan düşer', (tester) async {
      sahte.ihale.koy('Eldiven Alımı');
      sahte.rapor.sayilar = {'acik_ihale': 1};
      await ac(tester, Rol.kurum);

      await tester.bas(ihale('Eldiven Alımı'));
      await tester.bas(find.text('İhaleyi iptal et'));
      await tester.yaz('İptal nedeni', 'İhtiyaç ortadan kalktı.');
      sahte.rapor.sayilar = {'acik_ihale': 0};
      await tester.bas(anaDugme.last);
      await tester.geri();

      expect(baslik('Ana Sayfa'), findsOneWidget);
      expect(ihale('Eldiven Alımı'), findsNothing);
      expect(tester.widget<SayiKarti>(sayi('Açık ihale')).deger, '0');
    });
  });

  for (final rol in Rol.values) {
    ekranKurallari('E04 ${rol.ad}, dolu', (tester) async {
      sahte.urun.koy('Steril eldiven');
      for (final durum in [IhaleDurumu.acik, IhaleDurumu.kapali]) {
        sahte.ihale.koy(
          'Ameliyathane İçin Steril Cerrahi Eldiven Alımı',
          durum: durum,
        );
      }
      sahte.rapor.sayilar = {
        for (final kart in _kartlar[rol]!) kart.alan: 12345,
      };
      await ac(tester, rol);
    });
  }

  ekranKurallari('E04 ürünü olmayan firma', (tester) => ac(tester, Rol.firma));
}
