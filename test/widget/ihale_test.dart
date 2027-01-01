import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/teklif_sonucu.dart';
import 'package:medihale_mobil/widgets/etiketler.dart';
import 'package:medihale_mobil/widgets/ihale_karti.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() => sahte = Sahte());

  Future<void> ac(WidgetTester tester, Rol rol, String adres) async {
    sahte
      ..auth.kullaniciId = 'kisi'
      ..hesap(rol);
    await sahte.ac(tester);
    await tester.git(adres);
  }

  /// Sekme ekranı, alt çubuktan açılır.
  Future<void> sekme(WidgetTester tester, Rol rol, String ad) async {
    await ac(tester, rol, '/profil');
    await tester.geri();
    await tester.bas(find.widgetWithText(NavigationDestination, ad));
  }

  Finder kart(String baslik) => find.widgetWithText(IhaleKarti, baslik);
  Finder suzgec<T>(String etiket) =>
      find.widgetWithText(DropdownButtonFormField<T?>, etiket);
  List<String> basliklar(WidgetTester tester) => [
    for (final kart in tester.widgetList<IhaleKarti>(find.byType(IhaleKarti)))
      kart.ihale.baslik,
  ];

  Future<void> sec(WidgetTester tester, Finder alan, String secenek) async {
    await tester.bas(alan);
    await tester.tap(find.text(secenek).last);
    await tester.pumpAndSettle();
  }

  group('E05 İhaleler', () {
    Future<void> ac(WidgetTester tester, {Rol rol = Rol.firma}) =>
        sekme(tester, rol, 'İhaleler');

    Future<void> ara(WidgetTester tester, String kelime) async {
      await tester.enterText(find.byType(TextField), kelime);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    testWidgets('kartta başlık, kurum, ürün, durum ve kalan gün yazar', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester);
      for (final metin in [
        'Eldiven Alımı',
        'Şehir Hastanesi',
        'Cerrahi eldiven, 5.000 çift',
        'Açık',
        'Son 20 gün',
      ]) {
        expect(
          find.descendant(
            of: kart('Eldiven Alımı'),
            matching: find.text(metin),
          ),
          findsOneWidget,
          reason: metin,
        );
      }
    });

    testWidgets('K1 yüklenirken gösterge vardır, arama kutusu yerinde kalır', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester);
      final bekleyen = sahte.ihale.bekleyenArama = Completer<void>();
      await tester.enterText(find.byType(TextField), 'eldiven');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(kart('Eldiven Alımı'), findsNothing);
      expect(find.text('eldiven'), findsOneWidget);

      bekleyen.complete();
      await tester.pumpAndSettle();
      expect(kart('Eldiven Alımı'), findsOneWidget);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.ihale
        ..koy('Eldiven Alımı')
        ..hata = const BaglantiHatasi();
      await ac(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.ihale.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(kart('Eldiven Alımı'), findsOneWidget);
    });

    testWidgets('K1 açık ihale yoksa yazar, temizlenecek süzgeç yoktur', (
      tester,
    ) async {
      sahte.ihale.koy('Kapanan', durum: IhaleDurumu.kapali);
      await ac(tester);
      expect(find.text('Şu anda açık ihale yok.'), findsOneWidget);
      expect(find.text('Süzgeçleri temizle'), findsNothing);
      expect(find.textContaining('Temizle ('), findsNothing);
    });

    testWidgets('ilk açılışta yalnızca açık ihaleler istenir', (tester) async {
      sahte.ihale
        ..koy('Açık olan')
        ..koy('Kapanan', durum: IhaleDurumu.kapali);
      await ac(tester);
      expect(basliklar(tester), ['Açık olan']);
      expect(sahte.ihale.aramalar.single.durum, IhaleDurumu.acik);
    });

    testWidgets(
      'süzgeçler birlikte gider, sayısı yazar, tek dokunuşla temizlenir',
      (tester) async {
        sahte.ihale
          ..koy('Açık olan')
          ..koy('Kapanan', durum: IhaleDurumu.kapali)
          ..koy(
            'Kapanan kit',
            durum: IhaleDurumu.kapali,
            kategori: laboratuvar,
            tur: biyokimyaKiti,
          );
        await ac(tester);
        await sec(tester, suzgec<IhaleDurumu>('Durum'), 'Kapalı');
        expect(basliklar(tester), ['Kapanan', 'Kapanan kit']);
        expect(find.text('Temizle (1)'), findsOneWidget);

        await sec(tester, suzgec<int>('Kategori'), 'Laboratuvar');
        await sec(tester, suzgec<int>('Şehir'), 'Ankara');
        expect(basliklar(tester), ['Kapanan kit']);
        expect(sahte.ihale.aramalar.last, (
          kelime: '',
          durum: IhaleDurumu.kapali,
          kategoriId: laboratuvar.id,
          sehirId: 6,
        ));

        await tester.bas(find.text('Temizle (3)'));
        expect(basliklar(tester), ['Açık olan']);
        expect(find.textContaining('Temizle ('), findsNothing);
        expect(find.text('Hepsi'), findsNWidgets(2));
      },
    );

    testWidgets('durum süzgeci kaldırılınca hepsi görünür', (tester) async {
      for (final durum in IhaleDurumu.values) {
        sahte.ihale.koy(durum.name, durum: durum);
      }
      await ac(tester);
      tester.ekranBoyutu(const Size(400, 2000));
      await sec(tester, suzgec<IhaleDurumu>('Durum'), 'Hepsi');
      expect(basliklar(tester), hasLength(4));
      expect(find.text('Temizle (1)'), findsOneWidget);
    });

    testWidgets('uyan ihale yoksa yazar, süzgeçler ve arama temizlenir', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester);
      await ara(tester, 'olmayan');
      expect(find.text('Bu süzgeçlere uyan ihale yok.'), findsOneWidget);
      await tester.bas(find.text('Süzgeçleri temizle'));
      expect(kart('Eldiven Alımı'), findsOneWidget);
      expect(find.text('olmayan'), findsNothing);
    });

    testWidgets('arama, yazma durduktan 400 ms sonra başlar', (tester) async {
      await ac(tester);
      final once = sahte.ihale.aramalar.length;
      for (final kelime in ['e', 'el', 'eld']) {
        await tester.enterText(find.byType(TextField), kelime);
        await tester.pump(const Duration(milliseconds: 399));
      }
      expect(sahte.ihale.aramalar, hasLength(once));
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(sahte.ihale.aramalar.skip(once).single.kelime, 'eld');
    });

    testWidgets('bekleyen arama, süzgeç değişince onunla birlikte gider', (
      tester,
    ) async {
      await ac(tester);
      final once = sahte.ihale.aramalar.length;
      await tester.enterText(find.byType(TextField), 'eldiven');
      await tester.tap(suzgec<int>('Kategori'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Laboratuvar').last);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(sahte.ihale.aramalar.skip(once).toSet(), {
        (
          kelime: 'eldiven',
          durum: IhaleDurumu.acik,
          kategoriId: laboratuvar.id,
          sehirId: null,
        ),
      });
    });

    testWidgets('önceki aramanın geç gelen yanıtı listeye karışmaz', (
      tester,
    ) async {
      sahte.ihale
        ..koy('Eldiven Alımı')
        ..koy('Maske Alımı');
      await ac(tester);
      final ilk = sahte.ihale.bekleyenArama = Completer<void>();
      await tester.enterText(find.byType(TextField), 'eldiven');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      sahte.ihale.bekleyenArama = null;
      await ara(tester, 'maske');
      expect(basliklar(tester), ['Maske Alımı']);
      ilk.complete();
      await tester.pumpAndSettle();
      expect(basliklar(tester), ['Maske Alımı']);
    });

    testWidgets('20 ihaleden sonrası sona gelince yüklenir', (tester) async {
      for (var i = 1; i <= 45; i++) {
        sahte.ihale.koy('$i. ihale');
      }
      await ac(tester);
      expect(sahte.ihale.aramalar, hasLength(1));
      await tester.scrollUntilVisible(
        find.text('45. ihale'),
        500,
        scrollable: find.byType(Scrollable).hitTestable().first,
        maxScrolls: 200,
      );
      await tester.pumpAndSettle();
      expect(sahte.ihale.aramalar, hasLength(3));
      expect(find.text('45. ihale'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('devamı yüklenemezse eldekiler kalır, yeniden denenir', (
      tester,
    ) async {
      for (var i = 1; i <= 25; i++) {
        sahte.ihale.koy('$i. ihale');
      }
      sahte.ihale.devamHatasi = const BaglantiHatasi();
      await ac(tester);
      final liste = find.byType(Scrollable).hitTestable().first;
      await tester.scrollUntilVisible(
        find.text('Yeniden dene'),
        500,
        scrollable: liste,
        maxScrolls: 100,
      );
      expect(find.text('20. ihale'), findsOneWidget);
      expect(sahte.ihale.aramalar, hasLength(2));

      sahte.ihale.devamHatasi = null;
      await tester.bas(find.text('Yeniden dene'));
      await tester.scrollUntilVisible(
        find.text('25. ihale'),
        500,
        scrollable: liste,
      );
      expect(sahte.ihale.aramalar, hasLength(3));
    });

    testWidgets('aşağı çekince liste yeniden okunur', (tester) async {
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester);
      sahte.ihale.koy('Yeni açılan');
      await tester.asagiCek();
      expect(kart('Yeni açılan'), findsOneWidget);
    });

    testWidgets('kategoriler okunamasa da ihaleler listelenir', (tester) async {
      sahte.katalog.hata = const BaglantiHatasi();
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester);
      expect(kart('Eldiven Alımı'), findsOneWidget);
    });

    testWidgets('karta dokununca detay açılır, geri dönünce süzgeç durur', (
      tester,
    ) async {
      sahte.ihale
        ..koy('Eldiven Alımı')
        ..koy('Maske Alımı');
      await ac(tester);
      await ara(tester, 'maske');
      await tester.bas(kart('Maske Alımı'));
      expect(find.widgetWithText(AppBar, 'İhale Detayı'), findsOneWidget);
      await tester.geri();
      expect(basliklar(tester), ['Maske Alımı']);
    });
  });

  group('E06 İhale Detayı', () {
    const adres = '/ihaleler/ihale-1';

    testWidgets('ihalenin bilgileri ve numaralı şartları görünür', (
      tester,
    ) async {
      sahte.ihale
              .koy(
                'Eldiven Alımı',
                sartlar: ['Steril olmalı.', 'Pudrasız olmalı.'],
              )
              .soruSayisi =
          4;
      tester.ekranBoyutu(const Size(400, 1600));
      await ac(tester, Rol.denetci, adres);
      for (final metin in [
        'Eldiven Alımı',
        'Şehir Hastanesi, İstanbul',
        'Açık',
        'Cerrahi Malzeme',
        'Cerrahi eldiven',
        '5.000 çift',
        '4 Ocak 2027',
        '21 Şubat 2027',
        'Son 20 gün',
        'Ameliyathane için alınacaktır.',
        '1. Steril olmalı.',
        '2. Pudrasız olmalı.',
        'Sorular (4)',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
      }
    });

    testWidgets('G6 HTML olarak yazılan başlık düz metin görünür', (
      tester,
    ) async {
      sahte.ihale.koy('<b>deneme</b>', aciklama: '<script>x</script> metni');
      tester.ekranBoyutu(const Size(400, 1600));
      await ac(tester, Rol.firma, adres);
      expect(find.text('<b>deneme</b>'), findsOneWidget);
      expect(find.text('<script>x</script> metni'), findsOneWidget);
    });

    testWidgets('şartı olmayan ihalede bu yazar', (tester) async {
      sahte.ihale.koy('Eldiven Alımı');
      tester.ekranBoyutu(const Size(400, 1600));
      await ac(tester, Rol.yonetici, adres);
      expect(find.text('Bu ihalenin ek şartı yok.'), findsOneWidget);
    });

    testWidgets('G19 iptal edilen ihalenin nedeni en üstte yazar', (
      tester,
    ) async {
      sahte.ihale.koy(
        'Eldiven Alımı',
        durum: IhaleDurumu.iptal,
        iptalNedeni: 'Bütçe değişti.',
      );
      await ac(tester, Rol.firma, adres);
      final neden = find.text('Bu ihale iptal edildi. Nedeni: Bütçe değişti.');
      expect(
        tester.getTopLeft(neden).dy,
        lessThan(tester.getTopLeft(find.text('Eldiven Alımı')).dy),
      );
    });

    testWidgets('K1 silinmiş ihale ve bağlantı hatası görünür', (tester) async {
      await ac(tester, Rol.firma, adres);
      expect(find.text('Bu ihale artık yok.'), findsOneWidget);
      await tester.geri();

      sahte.ihale
        ..koy('Eldiven Alımı')
        ..hata = const BaglantiHatasi();
      await tester.git(adres);
      sahte.ihale.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.text('Eldiven Alımı'), findsOneWidget);
    });

    testWidgets('K1 firmanın ürünleri okunamadıysa da yeniden denenir', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı');
      sahte.urun.hata = const BaglantiHatasi();
      await ac(tester, Rol.firma, adres);
      sahte.urun.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.text('Eldiven Alımı'), findsOneWidget);
    });

    testWidgets('aşağı çekince yeniden okunur', (tester) async {
      final kayit = sahte.ihale.koy('Eldiven Alımı');
      await ac(tester, Rol.firma, adres);
      kayit.soruSayisi = 7;
      await tester.asagiCek();
      await tester.scrollUntilVisible(find.text('Sorular (7)'), 200);
    });

    group('düğmeler', () {
      const hepsi = [
        'Teklif ver',
        'Teklifimi düzenle',
        'Ürün ekle',
        'Düzenle',
        'Sil',
        'İhaleyi iptal et',
        'Teklifleri gör',
        'Kazananı seç',
      ];
      Set<String> gorunen() => {
        for (final ad in hepsi)
          if (find.text(ad).evaluate().isNotEmpty) ad,
      };

      testWidgets('G14 teklif sayısını yalnızca ihalenin kurumu ister', (
        tester,
      ) async {
        sahte.urun.koy('Steril eldiven');
        sahte.ihale.koy('Eldiven Alımı').teklifSayisi = 3;
        for (final (rol, dugmeler) in [
          (Rol.firma, {'Teklif ver'}),
          (Rol.denetci, <String>{}),
          (Rol.yonetici, <String>{}),
        ]) {
          await ac(tester, rol, adres);
          expect(gorunen(), dugmeler, reason: rol.ad);
          expect(find.textContaining('teklif verildi'), findsNothing);
          await tester.pumpWidget(const SizedBox());
        }
        expect(sahte.ihale.teklifSayisiIstekleri, isEmpty);

        await ac(tester, Rol.kurum, adres);
        expect(gorunen(), {'İhaleyi iptal et'});
        expect(find.text('3 teklif verildi'), findsOneWidget);
      });

      testWidgets('başka kurum düğme ve teklif sayısı görmez', (tester) async {
        sahte.ihale.koy('Eldiven Alımı', kurumId: 'kurum-2').teklifSayisi = 3;
        await ac(tester, Rol.kurum, adres);
        expect(gorunen(), isEmpty);
        expect(sahte.ihale.teklifSayisiIstekleri, isEmpty);
      });

      testWidgets('G10 ürünü olmayan firma ürün eklemeye gider', (
        tester,
      ) async {
        sahte.urun.koy('Santrifüj', kategori: laboratuvar);
        sahte.ihale.koy('Eldiven Alımı');
        await ac(tester, Rol.firma, adres);
        expect(gorunen(), {'Ürün ekle'});
        expect(
          find.text('Teklif vermek için bu alanda ürün ekleyin.'),
          findsOneWidget,
        );
        expect(find.byTooltip('Takip et'), findsNothing);

        await tester.bas(find.text('Ürün ekle'));
        await sec(
          tester,
          find.byType(DropdownButtonFormField<int>),
          'Cerrahi Malzeme',
        );
        await tester.yaz('Ürün adı', 'Steril eldiven');
        await tester.yaz('Açıklama', 'Kutuda 50 çift.');
        await tester.bas(find.text('Ürünü kaydet'));
        expect(gorunen(), {'Teklif ver'});
      });

      testWidgets('teklif veren firma kapanınca sonucunu görür', (
        tester,
      ) async {
        sahte.urun.koy('Steril eldiven');
        final kayit = sahte.ihale.koy('Eldiven Alımı')
          ..teklifSonucu = TeklifSonucu.bekliyor;
        await ac(tester, Rol.firma, adres);
        expect(gorunen(), {'Teklifimi düzenle'});
        expect(find.text('Teklifinizin sonucu'), findsNothing);
        await tester.pumpWidget(const SizedBox());

        sahte.ihale.kayitlar.clear();
        sahte.ihale
                .koy('Eldiven Alımı', durum: IhaleDurumu.kapali)
                .teklifSonucu =
            TeklifSonucu.kazandi;
        expect(kayit.ihale.durum, IhaleDurumu.acik);
        await ac(tester, Rol.firma, adres);
        expect(gorunen(), isEmpty);
        expect(find.text('Teklifinizin sonucu'), findsOneWidget);
        expect(find.text('Kazandı'), findsOneWidget);
      });

      testWidgets('kapanan ihalede kurum teklifleri görür, kazananı seçer', (
        tester,
      ) async {
        final kayit = sahte.ihale.koy(
          'Eldiven Alımı',
          durum: IhaleDurumu.kapali,
        );
        await ac(tester, Rol.kurum, adres);
        expect(gorunen(), {'Teklifleri gör'});
        expect(find.text('Teklif verilmedi'), findsOneWidget);

        kayit.teklifSayisi = 1;
        await tester.asagiCek();
        expect(gorunen(), {'Teklifleri gör', 'Kazananı seç'});

        kayit.sonucSecildi = true;
        await tester.asagiCek();
        expect(gorunen(), {'Teklifleri gör'});
      });

      testWidgets('düğmeler kendi adreslerini açar', (tester) async {
        sahte.urun.koy('Steril eldiven');
        sahte.ihale
          ..koy('Açık')
          ..koy('Kapalı', durum: IhaleDurumu.kapali).teklifSayisi = 1
          ..koy('Yakında', durum: IhaleDurumu.yakinda);
        for (final (rol, ihale, dugme, hedef) in [
          (Rol.firma, 1, 'Teklif ver', '/ihaleler/ihale-1/teklif'),
          (Rol.kurum, 2, 'Teklifleri gör', '/ihaleler/ihale-2/teklifler'),
          (Rol.kurum, 2, 'Kazananı seç', '/ihaleler/ihale-2/kazanan'),
          (Rol.kurum, 3, 'Düzenle', '/ihalelerim/ihale-3/duzenle'),
        ]) {
          await ac(tester, rol, '/ihaleler/ihale-$ihale');
          await tester.bas(find.text(dugme));
          expect(tester.yonlendirici.state.uri.path, hedef);
          await tester.pumpWidget(const SizedBox());
        }
      });
    });

    group('takip', () {
      setUp(() => sahte.urun.koy('Steril eldiven'));

      testWidgets('F12 düğme hemen değişir, kaydedilirken kapalıdır', (
        tester,
      ) async {
        final kayit = sahte.ihale.koy('Eldiven Alımı');
        await ac(tester, Rol.firma, adres);
        final bekleyen = sahte.ihale.bekleyenYazma = Completer<void>();
        await tester.tap(find.byTooltip('Takip et'));
        await tester.pump();
        expect(find.byTooltip('Takibi bırak'), findsOneWidget);
        expect(kayit.ihale.takipte, isFalse);
        await tester.tap(find.byTooltip('Takibi bırak'));
        await tester.pump();
        expect(find.byTooltip('Takibi bırak'), findsOneWidget);

        bekleyen.complete();
        await tester.pumpAndSettle();
        expect(kayit.ihale.takipte, isTrue);
        await tester.bas(find.byTooltip('Takibi bırak'));
        expect(kayit.ihale.takipte, isFalse);
      });

      testWidgets('kaydedilemezse eski haline döner ve mesaj çıkar', (
        tester,
      ) async {
        sahte.ihale
          ..koy('Eldiven Alımı')
          ..yazmaHatasi = const BaglantiHatasi();
        await ac(tester, Rol.firma, adres);
        await tester.bas(find.byTooltip('Takip et'));
        expect(find.byTooltip('Takip et'), findsOneWidget);
        expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      });
    });

    group('silme', () {
      setUp(() => sahte.ihale.koy('Eldiven', durum: IhaleDurumu.yakinda));

      testWidgets('G18 önce sorulur, silinince listeye dönülür', (
        tester,
      ) async {
        await sekme(tester, Rol.kurum, 'İhalelerim');
        await tester.bas(find.text('Yakında'));
        await tester.bas(kart('Eldiven'));
        await tester.bas(find.text('Sil'));
        expect(
          find.textContaining('“Eldiven” ihalesi silinir'),
          findsOneWidget,
        );
        await tester.bas(find.text('Vazgeç'));
        expect(sahte.ihale.kayitlar, hasLength(1));

        await tester.bas(find.text('Sil'));
        await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('Bu ihale artık yok.'), findsNothing);
        }
        await tester.pumpAndSettle();
        expect(find.text('İhale silindi.'), findsOneWidget);
        expect(find.text('Henüz ihale açmadınız.'), findsOneWidget);
      });

      testWidgets('silinemezse nedeni yazar, sayfa açık kalır', (tester) async {
        sahte.ihale.yazmaHatasi = const YetkiHatasi();
        await ac(tester, Rol.kurum, adres);
        await tester.bas(find.text('Sil'));
        await tester.bas(find.widgetWithText(FilledButton, 'Sil'));
        expect(find.text(const YetkiHatasi().mesaj), findsOneWidget);
        expect(find.text('Eldiven'), findsOneWidget);
        await tester.bas(find.text('Sil'));
        expect(find.text('İhale silinsin mi?'), findsOneWidget);
      });
    });

    group('iptal', () {
      final neden = alan('İptal nedeni');
      final onayla = find.widgetWithText(FilledButton, 'İhaleyi iptal et');

      Future<void> pencereAc(WidgetTester tester) async {
        sahte.ihale.koy('Eldiven Alımı');
        await ac(tester, Rol.kurum, adres);
        await tester.bas(find.text('İhaleyi iptal et'));
      }

      testWidgets('G19 sonucu yazar, neden 10-500 karakter olmadan gitmez', (
        tester,
      ) async {
        await pencereAc(tester);
        expect(
          find.text('Bu işlem geri alınamaz. Teklif tutarlarını göremezsiniz.'),
          findsOneWidget,
        );
        for (final uzunluk in [0, 9, 501]) {
          await tester.enterText(neden, 'a' * uzunluk);
          await tester.bas(onayla);
          expect(
            find.text('İptal nedeni 10 ile 500 karakter arasında olmalı.'),
            findsOneWidget,
            reason: '$uzunluk',
          );
        }
        expect(sahte.ihale.iptalNedeni, isNull);

        await tester.enterText(neden, '  ${'a' * 10} ');
        await tester.bas(onayla);
        expect(sahte.ihale.iptalNedeni, 'a' * 10);
        expect(find.text('İhale iptal edildi.'), findsOneWidget);
        expect(find.textContaining('Bu ihale iptal edildi.'), findsOneWidget);
        expect(find.text('İhaleyi iptal et'), findsNothing);
      });

      testWidgets('vazgeçince iptal edilmez, dışarı dokununca yazı silinmez', (
        tester,
      ) async {
        await pencereAc(tester);
        await tester.enterText(neden, 'Bütçe değişti.');
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.text('Bütçe değişti.'), findsOneWidget);
        await tester.bas(find.text('Vazgeç'));
        expect(sahte.ihale.iptalNedeni, isNull);
      });

      testWidgets('gönderilirken düğmeler kapalıdır, pencere kapanmaz', (
        tester,
      ) async {
        await pencereAc(tester);
        final bekleyen = sahte.ihale.bekleyenYazma = Completer<void>();
        await tester.enterText(neden, 'Bütçe değişti.');
        await tester.tap(onayla);
        await tester.pump();
        expect(tester.widget<FilledButton>(onayla).onPressed, isNull);
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(onayla, findsOneWidget);
        bekleyen.complete();
        await tester.pumpAndSettle();
        expect(onayla, findsNothing);
      });

      testWidgets('sunucu reddederse mesajı pencerede yazar, yazılan kalır', (
        tester,
      ) async {
        const mesaj = 'Yalnızca açık ihale iptal edilebilir.';
        await pencereAc(tester);
        sahte.ihale.yazmaHatasi = const KuralHatasi(mesaj, 'G19');
        await tester.enterText(neden, 'Bütçe değişti.');
        await tester.bas(onayla);
        expect(find.text(mesaj), findsOneWidget);
        expect(find.text('Bütçe değişti.'), findsOneWidget);
      });
    });
  });

  group('E15 İhalelerim', () {
    Future<void> ac(WidgetTester tester) =>
        sekme(tester, Rol.kurum, 'İhalelerim');

    testWidgets('ihaleler durum sekmelerine ayrılır, başkasınınki gelmez', (
      tester,
    ) async {
      for (final durum in IhaleDurumu.values) {
        sahte.ihale.koy('${durum.name} ihale', durum: durum);
      }
      sahte.ihale.koy('Başka kurumun', kurumId: 'kurum-2');
      await ac(tester);
      expect(
        [
          for (final sekme in tester.widgetList<Tab>(find.byType(Tab)))
            sekme.text,
        ],
        ['Açık', 'Yakında', 'Kapalı', 'İptal'],
      );

      expect(basliklar(tester), ['acik ihale']);
      for (final durum in [
        IhaleDurumu.yakinda,
        IhaleDurumu.kapali,
        IhaleDurumu.iptal,
      ]) {
        await tester.bas(find.widgetWithText(Tab, durum.ad));
        expect(basliklar(tester), ['${durum.name} ihale']);
      }
    });

    testWidgets('sonuç bekleyen ihaleler üstte ve etiketlidir', (tester) async {
      sahte.ihale
        ..koy(
          'Sonuçlanan',
          durum: IhaleDurumu.kapali,
          kalanGun: -1,
        ).sonucSecildi = true
        ..koy('Bekleyen eski', durum: IhaleDurumu.kapali, kalanGun: -9)
        ..koy('Bekleyen yeni', durum: IhaleDurumu.kapali, kalanGun: -5);
      await ac(tester);
      await tester.bas(find.widgetWithText(Tab, 'Kapalı'));
      expect(basliklar(tester), [
        'Bekleyen yeni',
        'Bekleyen eski',
        'Sonuçlanan',
      ]);
      expect(
        find.widgetWithText(UyariEtiketi, 'Sonuç bekliyor'),
        findsNWidgets(2),
      );
      expect(
        find.descendant(
          of: kart('Sonuçlanan'),
          matching: find.byType(UyariEtiketi),
        ),
        findsNothing,
      );
    });

    testWidgets('G22 sonucu göremeyen kuruma "Sonuç bekliyor" yazılmaz', (
      tester,
    ) async {
      sahte
        ..ihale.koy('Kapanan', durum: IhaleDurumu.kapali)
        ..auth.kullaniciId = 'kisi'
        ..hesap(Rol.kurum, yetkiler: {Yetki.ihaleOku, Yetki.ihaleYaz});
      await sahte.ac(tester);
      await tester.bas(
        find.widgetWithText(NavigationDestination, 'İhalelerim'),
      );
      await tester.bas(find.widgetWithText(Tab, 'Kapalı'));
      expect(kart('Kapanan'), findsOneWidget);
      expect(find.byType(UyariEtiketi), findsNothing);
    });

    testWidgets('K1 hiç ihale yoksa ve sekme boşsa nedeni yazar', (
      tester,
    ) async {
      await ac(tester);
      expect(find.text('Henüz ihale açmadınız.'), findsOneWidget);
      sahte.ihale.koy('Kapanan', durum: IhaleDurumu.kapali);
      await tester.pumpWidget(const SizedBox());
      await ac(tester);
      expect(find.text('Açık ihaleniz yok.'), findsOneWidget);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.ihale
        ..koy('Eldiven Alımı')
        ..hata = const BaglantiHatasi();
      await ac(tester);
      sahte.ihale.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(kart('Eldiven Alımı'), findsOneWidget);
    });
  });

  group('E16 İhale Formu', () {
    final bugun = DateUtils.dateOnly(DateTime.now());
    DateTime gunSonra(int gun) =>
        DateTime(bugun.year, bugun.month, bugun.day + gun);
    final gonder = find.widgetWithText(FilledButton, 'İhaleyi aç');
    final kategori = find.byType(DropdownButtonFormField<int>).first;
    final urun = find.byType(DropdownButtonFormField<int>).last;

    Future<void> ac(WidgetTester tester) async {
      tester.ekranBoyutu(const Size(400, 1600));
      await sekme(tester, Rol.kurum, 'İhalelerim');
      await tester.bas(find.text('İhale aç'));
    }

    Future<void> duzenle(WidgetTester tester, {Rol rol = Rol.kurum}) async {
      tester.ekranBoyutu(const Size(400, 1600));
      await sekme(tester, rol, rol == Rol.kurum ? 'İhalelerim' : 'İhaleler');
      await tester.git('/ihaleler/ihale-1');
      await tester.git('/ihalelerim/ihale-1/duzenle');
    }

    Future<void> takvimAc(WidgetTester tester, String etiket) =>
        tester.bas(find.widgetWithText(InputDecorator, etiket));

    /// Takvimde günü yazarak seçer.
    Future<void> tarihSec(
      WidgetTester tester,
      String etiket,
      DateTime tarih,
    ) async {
      await takvimAc(tester, etiket);
      await tester.bas(find.byIcon(Icons.edit_outlined));
      await tester.enterText(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextField),
        ),
        '${tarih.day.toString().padLeft(2, '0')}.'
        '${tarih.month.toString().padLeft(2, '0')}.${tarih.year}',
      );
      await tester.bas(find.text('Tamam'));
    }

    Future<void> sartYaz(WidgetTester tester, int no, String metin) async {
      if (alan('$no. şartın metni').evaluate().isEmpty) {
        await tester.bas(find.text('Şart ekle'));
      }
      await tester.yaz('$no. şartın metni', metin);
    }

    Future<void> doldur(WidgetTester tester) async {
      await sec(tester, kategori, 'Cerrahi Malzeme');
      await sec(tester, urun, 'Cerrahi eldiven');
      await tester.yaz('Miktar', '5000');
      await tester.yaz('Başlık', ' Eldiven Alımı ');
      await tester.yaz('Açıklama', 'Ameliyathane için alınacaktır.');
      await tarihSec(tester, 'Yayın tarihi', gunSonra(1));
      await tarihSec(tester, 'Son tarih', gunSonra(12));
    }

    testWidgets('F10 doldurulan form kaydedilir, İhale Detayı açılır', (
      tester,
    ) async {
      await ac(tester);
      await doldur(tester);
      await sartYaz(tester, 1, ' Steril olmalı. ');
      await sartYaz(tester, 2, 'Pudrasız olmalı.');
      await tester.bas(gonder);

      final taslak = sahte.ihale.taslak!;
      expect(taslak.sartlar, ['Steril olmalı.', 'Pudrasız olmalı.']);
      expect(
        (
          taslak.baslik,
          taslak.aciklama,
          taslak.kategoriId,
          taslak.urunTuruId,
          taslak.miktar,
          taslak.yayinTarihi,
          taslak.sonTarih,
        ),
        (
          'Eldiven Alımı',
          'Ameliyathane için alınacaktır.',
          cerrahi.id,
          eldiven.id,
          5000,
          gunSonra(1),
          gunSonra(12),
        ),
      );
      expect(find.text('İhale açıldı.'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'İhale Detayı'), findsOneWidget);

      await tester.geri();
      expect(find.byType(Form), findsNothing);
      expect(kart('Eldiven Alımı'), findsOneWidget);
    });

    testWidgets('boş form gönderilmez, her alanın altında nedeni yazar', (
      tester,
    ) async {
      await ac(tester);
      await tester.bas(find.text('Şart ekle'));
      await tester.bas(gonder);
      for (final mesaj in [
        'Listeden bir kategori seçin.',
        'Listeden istenen ürünü seçin.',
        'Miktarı yazın.',
        'Başlık 3 ile 150 karakter arasında olmalı.',
        'Açıklama 10 ile 2000 karakter arasında olmalı.',
        'Yayın tarihini seçin.',
        'Son tarihi seçin.',
        'Her şart 3 ile 300 karakter arasında olmalı.',
      ]) {
        expect(find.text(mesaj), findsOneWidget, reason: mesaj);
      }
      expect(sahte.ihale.taslak, isNull);
    });

    testWidgets('G1 G9 sınırın dışındaki başlık ve miktar gönderilmez', (
      tester,
    ) async {
      await ac(tester);
      await doldur(tester);
      for (final (etiket, metin) in [
        ('Başlık', 'a' * 2),
        ('Başlık', 'a' * 151),
        ('Miktar', '0'),
        ('Miktar', '1000001'),
      ]) {
        await tester.yaz('Başlık', 'Eldiven Alımı');
        await tester.yaz('Miktar', '5000');
        await tester.yaz(etiket, metin);
        await tester.bas(gonder);
        expect(sahte.ihale.taslak, isNull, reason: '$etiket: $metin');
      }
    });

    testWidgets('G3 pasif kategori ve ürün türü listede yoktur', (
      tester,
    ) async {
      await ac(tester);
      expect(find.text('Önce kategori seçin.'), findsOneWidget);
      await tester.bas(kategori);
      expect(find.text('Cerrahi Malzeme'), findsOneWidget);
      expect(find.text('Eski Kategori'), findsNothing);
      await tester.tap(find.text('Cerrahi Malzeme').last);
      await tester.pumpAndSettle();
      await tester.bas(urun);
      expect(find.text('Cerrahi makas'), findsOneWidget);
      expect(find.text('Eski ürün türü'), findsNothing);
      expect(find.text('Biyokimya kiti'), findsNothing);
    });

    testWidgets('G9 kategori değişince ürün boşalır, birim de gider', (
      tester,
    ) async {
      await ac(tester);
      await doldur(tester);
      expect(find.text('çift'), findsOneWidget);

      await sec(tester, kategori, 'Cerrahi Malzeme');
      expect(find.text('Cerrahi eldiven'), findsOneWidget);

      await sec(tester, kategori, 'Laboratuvar');
      expect(find.text('Cerrahi eldiven'), findsNothing);
      expect(find.text('çift'), findsNothing);
      await tester.bas(gonder);
      expect(find.text('Listeden istenen ürünü seçin.'), findsOneWidget);
      expect(sahte.ihale.taslak, isNull);

      await sec(tester, urun, 'Biyokimya kiti');
      expect(find.text('kutu'), findsOneWidget);
      await tester.bas(gonder);
      expect(sahte.ihale.taslak?.urunTuruId, biyokimyaKiti.id);
    });

    testWidgets('G18 takvim bugünden, son tarih yayın gününden başlar', (
      tester,
    ) async {
      DatePickerDialog takvim() => tester.widget(find.byType(DatePickerDialog));
      await ac(tester);
      await takvimAc(tester, 'Yayın tarihi');
      expect(takvim().firstDate, bugun);
      expect(takvim().initialDate, bugun);
      expect(takvim().lastDate, DateTime(2100, 12, 31));
      await tester.bas(find.text('İptal'));
      expect(find.byIcon(Icons.calendar_today_outlined), findsNWidgets(2));

      await tarihSec(tester, 'Yayın tarihi', gunSonra(3));
      await takvimAc(tester, 'Son tarih');
      expect(takvim().firstDate, gunSonra(3));
      expect(takvim().initialDate, gunSonra(3));
    });

    testWidgets('G5 yayın tarihi sonradan ileri alınırsa kayıt durur', (
      tester,
    ) async {
      const mesaj = 'Son tarih yayın tarihinden önce olamaz.';
      await ac(tester);
      await doldur(tester);
      await tarihSec(tester, 'Yayın tarihi', gunSonra(13));
      await tester.bas(gonder);
      expect(find.text(mesaj), findsOneWidget);
      expect(sahte.ihale.taslak, isNull);

      await tarihSec(tester, 'Son tarih', gunSonra(13));
      expect(find.text(mesaj), findsNothing);
      await tester.bas(gonder);
      expect(sahte.ihale.taslak?.sonTarih, gunSonra(13));
    });

    testWidgets('G23 şartlar sıralanır ve silinir, son hali kaydedilir', (
      tester,
    ) async {
      List<String> yazilanlar() => [
        for (var no = 1; alan('$no. şartın metni').evaluate().isNotEmpty; no++)
          tester
              .widget<TextFormField>(alan('$no. şartın metni'))
              .controller!
              .text,
      ];
      bool acikMi(String dugme) =>
          tester
              .widget<IconButton>(
                find.ancestor(
                  of: find.byTooltip(dugme),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed !=
          null;

      await ac(tester);
      await doldur(tester);
      for (final (sira, metin) in ['Birinci', 'İkinci', 'Üçüncü'].indexed) {
        await sartYaz(tester, sira + 1, metin);
      }
      expect(acikMi('1. şartı yukarı taşı'), isFalse);
      expect(acikMi('3. şartı aşağı taşı'), isFalse);

      await tester.bas(find.byTooltip('3. şartı yukarı taşı'));
      expect(yazilanlar(), ['Birinci', 'Üçüncü', 'İkinci']);
      await tester.bas(find.byTooltip('1. şartı aşağı taşı'));
      expect(yazilanlar(), ['Üçüncü', 'Birinci', 'İkinci']);
      await tester.bas(find.byTooltip('2. şartı sil'));
      expect(yazilanlar(), ['Üçüncü', 'İkinci']);

      await tester.bas(gonder);
      expect(sahte.ihale.taslak?.sartlar, ['Üçüncü', 'İkinci']);
    });

    testWidgets('en çok 20 şart eklenir', (tester) async {
      final ekle = find.widgetWithText(OutlinedButton, 'Şart ekle');
      await ac(tester);
      tester.ekranBoyutu(const Size(400, 5000));
      for (var i = 0; i < 20; i++) {
        expect(tester.widget<OutlinedButton>(ekle).onPressed, isNotNull);
        await tester.bas(ekle);
      }
      expect(alan('20. şartın metni'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(ekle).onPressed, isNull);
      await tester.bas(find.byTooltip('7. şartı sil'));
      expect(tester.widget<OutlinedButton>(ekle).onPressed, isNotNull);
    });

    testWidgets('gönderilirken düğme kapalıdır, ikinci istek gitmez', (
      tester,
    ) async {
      await ac(tester);
      await doldur(tester);
      final bekleyen = sahte.ihale.bekleyenYazma = Completer<void>();
      await tester.tap(gonder);
      await tester.pump();
      expect(tester.widget<FilledButton>(anaDugme).onPressed, isNull);
      await tester.tap(anaDugme);
      bekleyen.complete();
      await tester.pumpAndSettle();
      expect(sahte.ihale.kayitlar, hasLength(1));
    });

    testWidgets('sunucu reddederse nedeni yazar, yazılanlar kalır', (
      tester,
    ) async {
      const mesaj = 'Yayın tarihi bugünden önce olamaz.';
      await ac(tester);
      await doldur(tester);
      await sartYaz(tester, 1, 'Steril olmalı.');
      sahte.ihale.yazmaHatasi = const KuralHatasi(mesaj, 'G18');
      await tester.bas(gonder);
      expect(find.text(mesaj), findsOneWidget);
      for (final metin in [
        ' Eldiven Alımı ',
        '5000',
        'Cerrahi eldiven',
        'Steril olmalı.',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
      }
      sahte.ihale.yazmaHatasi = null;
      await tester.bas(gonder);
      expect(find.text('İhale açıldı.'), findsOneWidget);
    });

    testWidgets('yalnızca şart eklenmiş form da kapatılırken sorulur', (
      tester,
    ) async {
      await ac(tester);
      await tester.bas(find.text('Şart ekle'));
      await tester.geri();
      expect(find.text('Yazdıklarınız silinsin mi?'), findsOneWidget);
      await tester.bas(find.text('Çık'));
      expect(find.byType(Form), findsNothing);
    });

    testWidgets('K1 kategoriler okunamazsa yeniden denenir', (tester) async {
      sahte.katalog.hata = const BaglantiHatasi();
      await ac(tester);
      expect(gonder, findsNothing);
      sahte.katalog.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(gonder, findsOneWidget);
    });

    testWidgets('düzenlemede ürün kilitlidir, kaydedince detay yenilenir', (
      tester,
    ) async {
      sahte.ihale.koy(
        'Eldiven Alımı',
        durum: IhaleDurumu.yakinda,
        sartlar: ['Steril olmalı.'],
      );
      await duzenle(tester);
      expect(find.byType(DropdownButtonFormField<int>), findsNothing);
      expect(
        find.text('Firmalara bildirim gittiği için değiştirilemez.'),
        findsOneWidget,
      );
      for (final metin in [
        'Cerrahi eldiven',
        '5000',
        'çift',
        'Eldiven Alımı',
        'Ameliyathane için alınacaktır.',
        '4 Ocak 2027',
        '21 Şubat 2027',
        'Steril olmalı.',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
      }

      await tester.yaz('Başlık', 'Yeni başlık');
      await sartYaz(tester, 2, 'Pudrasız olmalı.');
      await tester.bas(find.text('İhaleyi kaydet'));
      expect(sahte.ihale.taslak?.kategoriId, cerrahi.id);
      expect(sahte.ihale.taslak?.urunTuruId, eldiven.id);
      expect(sahte.ihale.taslak?.yayinTarihi, DateTime(2027, 1, 4));
      expect(find.text('İhale kaydedildi.'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'İhale Detayı'), findsOneWidget);
      expect(find.text('Yeni başlık'), findsOneWidget);
      expect(find.text('2. Pudrasız olmalı.'), findsOneWidget);
    });

    testWidgets('G18 yayınlanan veya başkasının ihalesi düzenlenemez', (
      tester,
    ) async {
      for (final (durum, kurumId) in [
        (IhaleDurumu.acik, 'kurum-1'),
        (IhaleDurumu.kapali, 'kurum-1'),
        (IhaleDurumu.iptal, 'kurum-1'),
        (IhaleDurumu.yakinda, 'kurum-2'),
      ]) {
        sahte.ihale.kayitlar.clear();
        sahte.ihale.koy('Eldiven Alımı', durum: durum, kurumId: kurumId);
        await duzenle(tester);
        final neden = '${durum.name}, $kurumId';
        expect(
          find.textContaining('Bu ihale düzenlenemez.'),
          findsOneWidget,
          reason: neden,
        );
        expect(find.byType(Form), findsNothing, reason: neden);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('K1 düzenlenecek ihale okunamazsa yeniden denenir', (
      tester,
    ) async {
      sahte.ihale
        ..koy('Eldiven Alımı', durum: IhaleDurumu.yakinda)
        ..hata = const BaglantiHatasi();
      await sekme(tester, Rol.kurum, 'İhalelerim');
      await tester.git('/ihalelerim/ihale-1/duzenle');
      sahte.ihale.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(alan('Başlık'), findsOneWidget);
    });
  });

  group('E24 Takip Ettiklerim', () {
    const adres = '/takip';

    testWidgets('süren ihaleler yakın tarihten başlar, bitenler sondadır', (
      tester,
    ) async {
      sahte.ihale
        ..koy('Kapanan', takipte: true, durum: IhaleDurumu.kapali, kalanGun: -3)
        ..koy('Uzak', takipte: true, kalanGun: 20)
        ..koy('Yakın', takipte: true, kalanGun: 5)
        ..koy('Takip edilmeyen');
      tester.ekranBoyutu(const Size(400, 1600));
      await ac(tester, Rol.firma, adres);
      expect(basliklar(tester), ['Yakın', 'Uzak', 'Kapanan']);
    });

    testWidgets('son 3 günde teklif verilmediyse uyarır', (tester) async {
      sahte.ihale
        ..koy('4 gün', takipte: true, kalanGun: 4)
        ..koy('3 gün', takipte: true, kalanGun: 3)
        ..koy('Son gün', takipte: true, kalanGun: 0)
        ..koy('Teklif verilen', takipte: true, kalanGun: 1).teklifSonucu =
            TeklifSonucu.bekliyor
        ..koy('Biten', takipte: true, kalanGun: -1, durum: IhaleDurumu.kapali);
      tester.ekranBoyutu(const Size(400, 1600));
      await ac(tester, Rol.firma, adres);
      expect(
        {
          for (final kart in tester.widgetList<IhaleKarti>(
            find.byType(IhaleKarti),
          ))
            if (kart.uyari == 'Teklif vermediniz') kart.ihale.baslik,
        },
        {'3 gün', 'Son gün'},
      );
    });

    testWidgets('karttan takip bırakılır, hata olursa kart geri gelir', (
      tester,
    ) async {
      final kayit = sahte.ihale.koy('Eldiven Alımı', takipte: true);
      await ac(tester, Rol.firma, adres);
      sahte.ihale.yazmaHatasi = const BaglantiHatasi();
      await tester.bas(find.text('Takibi bırak'));
      expect(kart('Eldiven Alımı'), findsOneWidget);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);

      sahte.ihale.yazmaHatasi = null;
      await tester.bas(find.text('Takibi bırak'));
      expect(kart('Eldiven Alımı'), findsNothing);
      expect(kayit.ihale.takipte, isFalse);
    });

    testWidgets('detayda takip edilen ihale listeye düşer', (tester) async {
      sahte.urun.koy('Steril eldiven');
      sahte.ihale.koy('Eldiven Alımı');
      await ac(tester, Rol.firma, adres);
      expect(find.textContaining('Takip ettiğiniz ihale yok.'), findsOneWidget);
      await tester.git('/ihaleler/ihale-1');
      await tester.bas(find.byTooltip('Takip et'));
      await tester.geri();
      expect(kart('Eldiven Alımı'), findsOneWidget);
    });

    testWidgets('K1 boşken ihalelere gidilir, hata yeniden denenir', (
      tester,
    ) async {
      await ac(tester, Rol.firma, adres);
      await tester.bas(find.text('İhalelere git'));
      expect(find.widgetWithText(AppBar, 'İhaleler'), findsOneWidget);

      sahte.ihale
        ..koy('Eldiven Alımı', takipte: true)
        ..hata = const BaglantiHatasi();
      await tester.git(adres);
      sahte.ihale.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(kart('Eldiven Alımı'), findsOneWidget);
    });
  });

  // Ekran kuralları

  final uzun = 'Uzun ihale başlığı ' * 8;

  ekranKurallari('E05 İhaleler', (tester) async {
    sahte.ihale
      ..koy(uzun)
      ..koy('Kısa', kategori: laboratuvar, tur: biyokimyaKiti);
    await sekme(tester, Rol.firma, 'İhaleler');
    await sec(tester, suzgec<IhaleDurumu>('Durum'), 'Hepsi');
  });

  ekranKurallari('E06 İhale Detayı, firma', (tester) async {
    sahte.urun.koy('Steril eldiven');
    sahte.ihale
            .koy(
              uzun,
              aciklama: 'Uzun açıklama. ' * 40,
              sartlar: ['Uzun şart metni. ' * 15, 'Kısa şart.'],
            )
            .teklifSonucu =
        TeklifSonucu.bekliyor;
    await ac(tester, Rol.firma, '/ihaleler/ihale-1');
  });

  ekranKurallari('E06 İhale Detayı, kurum', (tester) async {
    sahte.ihale.koy(uzun, durum: IhaleDurumu.kapali);
    await ac(tester, Rol.kurum, '/ihaleler/ihale-1');
  });

  ekranKurallari('E06 İhale Detayı, düğmesiz', (tester) async {
    sahte.ihale.koy(
      uzun,
      durum: IhaleDurumu.iptal,
      iptalNedeni: 'Uzun iptal nedeni. ' * 20,
    );
    await ac(tester, Rol.yonetici, '/ihaleler/ihale-1');
  });

  ekranKurallari('E06 ürünü olmayan firma', (tester) async {
    sahte.ihale.koy(uzun);
    await ac(tester, Rol.firma, '/ihaleler/ihale-1');
  });

  ekranKurallari('E06 iptal penceresi, hatalı', (tester) async {
    sahte.ihale
      ..koy(uzun)
      ..yazmaHatasi = const KuralHatasi(
        'Yalnızca açık ihale iptal edilebilir.',
      );
    await ac(tester, Rol.kurum, '/ihaleler/ihale-1');
    await tester.bas(find.text('İhaleyi iptal et'));
    await tester.enterText(alan('İptal nedeni'), 'Bütçe değişti.');
    await tester.bas(find.widgetWithText(FilledButton, 'İhaleyi iptal et'));
  });

  ekranKurallari('E15 İhalelerim', (tester) async {
    sahte.ihale
      ..koy(uzun, durum: IhaleDurumu.kapali)
      ..koy('Kısa', durum: IhaleDurumu.kapali).sonucSecildi = true;
    await sekme(tester, Rol.kurum, 'İhalelerim');
    await tester.bas(find.widgetWithText(Tab, 'Kapalı'));
  });

  ekranKurallari('E16 İhale Formu, hatalı', (tester) async {
    await ac(tester, Rol.kurum, '/ihalelerim/yeni');
    // Kategori seçilmeden ürün alanı kapalıdır, karşıtlık kuralı kapalı alanları kapsamaz.
    await sec(
      tester,
      find.byType(DropdownButtonFormField<int>).first,
      'Cerrahi Malzeme',
    );
    await tester.bas(find.text('Şart ekle'));
    await tester.bas(find.text('Şart ekle'));
    await tester.bas(anaDugme);
  });

  ekranKurallari('E16 İhaleyi düzenle', (tester) async {
    sahte.ihale.koy(
      uzun,
      durum: IhaleDurumu.yakinda,
      aciklama: 'Uzun açıklama. ' * 40,
      sartlar: ['Uzun şart metni. ' * 15],
    );
    await ac(tester, Rol.kurum, '/ihalelerim/ihale-1/duzenle');
  });

  ekranKurallari('E24 Takip Ettiklerim', (tester) async {
    sahte.ihale
      ..koy(uzun, takipte: true, kalanGun: 0)
      ..koy('Kısa', takipte: true);
    await ac(tester, Rol.firma, '/takip');
  });
}
