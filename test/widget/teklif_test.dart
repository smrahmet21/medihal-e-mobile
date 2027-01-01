import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/teklif_araligi.dart';
import 'package:medihale_mobil/models/teklif_sonucu.dart';
import 'package:medihale_mobil/screens/teklif/teklif_formu_screen.dart';
import 'package:medihale_mobil/widgets/etiketler.dart';
import 'package:medihale_mobil/widgets/teklif_karti.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

const _ihale = '/ihaleler/ihale-1';
const _sartlar = ['Steril olmalı.', 'Kutuda 50 çift olmalı.'];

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

  String adres(WidgetTester tester) => tester.yonlendirici.state.uri.path;
  Finder dugme(String ad) => find.widgetWithText(FilledButton, ad);

  group('E21 Teklif Formu', () {
    const formAdresi = '$_ihale/teklif';
    const aralik = TeklifAraligi(
      altKurus: 4500,
      ortaKurus: 4800,
      ustKurus: 5500,
      teklifSayisi: 6,
    );
    const toplam = '5.000 çift × 48,50 TL = 242.500,00 TL';

    Future<void> formuAc(
      WidgetTester tester, {
      List<String> sartlar = const [],
    }) async {
      if (sahte.urun.urunler.isEmpty) sahte.urun.koy('Steril eldiven');
      if (sahte.ihale.kayitlar.isEmpty) {
        sahte.ihale.koy('Eldiven Alımı', sartlar: sartlar);
      }
      await ac(tester, Rol.firma, formAdresi);
    }

    Future<void> doldur(WidgetTester tester, {String fiyat = '48,50'}) async {
      await tester.yaz('Birim fiyat', fiyat);
      await tester.yaz('Teslim süresi', '10');
    }

    testWidgets('üstte ihalenin özeti, altta gerçek son tarih yazar', (
      tester,
    ) async {
      await formuAc(tester);
      for (final metin in [
        'Eldiven Alımı',
        'Cerrahi eldiven',
        '5.000 çift',
        '21 Şubat 2027',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
      }
      expect(
        find.text(
          'Teklifinizi diğer firmalar hiçbir zaman, kurum ise 21 Şubat 2027 günü bitene kadar göremez.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'K3 fiyat yazıldıkça toplam hesaplanır, yarım değerde gizlenir',
      (tester) async {
        await formuAc(tester);
        expect(find.textContaining('×'), findsNothing);
        for (final (yazilan, beklenen) in [
          ('48', '5.000 çift × 48,00 TL = 240.000,00 TL'),
          ('48,', null),
          ('48,5', toplam),
          ('48,50', toplam),
          ('48.50', toplam),
          ('48,505', null),
          ('0', null),
          ('', null),
        ]) {
          await tester.yaz('Birim fiyat', yazilan);
          expect(
            find.textContaining('×'),
            beklenen == null ? findsNothing : findsOneWidget,
            reason: yazilan,
          );
          if (beklenen != null) expect(find.text(beklenen), findsOneWidget);
          expect(find.textContaining('yazın.'), findsNothing, reason: yazilan);
        }
      },
    );

    testWidgets('G12 geçersiz fiyat ve teslim süresi gönderilmez', (
      tester,
    ) async {
      await formuAc(tester);
      for (final (fiyat, teslim, mesaj) in [
        ('', '10', 'Birim fiyatı yazın.'),
        (
          '1.250,00',
          '10',
          'Tutarı 48,50 biçiminde yazın, binlik ayırıcı kullanmayın.',
        ),
        ('0', '10', 'Birim fiyat 0,01 ile 10.000.000 TL arasında olmalı.'),
        ('48,50', '0', 'Teslim süresi 1 ile 365 gün arasında olmalı.'),
        ('48,50', '366', 'Teslim süresi 1 ile 365 gün arasında olmalı.'),
      ]) {
        await tester.yaz('Birim fiyat', fiyat);
        await tester.yaz('Teslim süresi', teslim);
        await tester.bas(dugme('Teklifi gönder'));
        expect(find.textContaining(mesaj), findsOneWidget, reason: mesaj);
      }
      expect(sahte.teklif.taslak, isNull);
    });

    testWidgets(
      'G23 şartlar seçilmemiş gelir, yanıtlanmayan şarta kaydırılır',
      (tester) async {
        tester.ekranBoyutu(const Size(360, 640));
        await formuAc(tester, sartlar: _sartlar);
        expect(
          tester
              .widgetList<RadioGroup<bool>>(find.byType(RadioGroup<bool>))
              .map((grup) => grup.groupValue),
          [null, null],
        );

        await doldur(tester);
        await tester.bas(find.text('Karşılıyor').first);
        await tester.bas(dugme('Teklifi gönder'));
        final hata = find.text('Karşılıyor veya Karşılamıyor seçin.');
        expect(hata, findsOneWidget);
        expect(
          tester.getRect(find.text('2. Kutuda 50 çift olmalı.')).top,
          inInclusiveRange(0, 640),
        );
        expect(sahte.teklif.taslak, isNull);

        await tester.bas(find.text('Karşılamıyor').last);
        expect(hata, findsNothing);
      },
    );

    testWidgets('ekran okuyucu şartı seçeneklerden önce, ayrı okur', (
      tester,
    ) async {
      final anlam = tester.ensureSemantics();
      await formuAc(tester, sartlar: _sartlar);
      expect(
        tester.getSemantics(find.text('1. Steril olmalı.')).label,
        '1. Steril olmalı.',
      );
      anlam.dispose();
    });

    testWidgets('bütün alanlar kuruş olarak gönderilir, sayfa kapanır', (
      tester,
    ) async {
      await formuAc(tester, sartlar: _sartlar);
      await doldur(tester);
      await tester.yaz('Açıklama', '  Kutuda 50 çift.  ');
      await tester.bas(find.text('Karşılıyor').first);
      await tester.bas(find.text('Karşılamıyor').last);
      await tester.yaz('2. şart için açıklama', ' Kutuda 100 çift. ');
      await tester.bas(dugme('Teklifi gönder'));

      final taslak = sahte.teklif.taslak!;
      expect(
        (taslak.urunId, taslak.birimFiyatKurus, taslak.teslimGunu),
        ('urun-1', 4850, 10),
      );
      expect(taslak.aciklama, 'Kutuda 50 çift.');
      expect(taslak.yanitlar, [
        (sartId: 'ihale-1-0', karsiliyor: true, aciklama: ''),
        (sartId: 'ihale-1-1', karsiliyor: false, aciklama: 'Kutuda 100 çift.'),
      ]);
      expect(find.text('Teklifiniz verildi.'), findsOneWidget);
      expect(find.byType(TeklifFormuScreen), findsNothing);
    });

    testWidgets('G10 birden çok ürün varsa seçilmeden gönderilmez', (
      tester,
    ) async {
      sahte.urun
        ..koy('Steril eldiven')
        ..koy('Pudrasız eldiven')
        ..koy('Santrifüj', kategori: laboratuvar);
      await formuAc(tester);
      await doldur(tester);
      await tester.bas(dugme('Teklifi gönder'));
      expect(find.text('Listeden bir ürün seçin.'), findsOneWidget);

      await tester.bas(find.byType(DropdownButtonFormField<String>));
      expect(find.text('Santrifüj'), findsNothing);
      await tester.tap(find.text('Pudrasız eldiven').last);
      await tester.pumpAndSettle();
      await tester.bas(dugme('Teklifi gönder'));
      expect(sahte.teklif.taslak?.urunId, 'urun-2');
    });

    testWidgets('gönderilirken düğme kapalıdır, iki kez gönderilmez', (
      tester,
    ) async {
      await formuAc(tester);
      await doldur(tester);
      final bekleyen = sahte.teklif.bekleyenYazma = Completer<void>();
      await tester.ensureVisible(anaDugme);
      await tester.tap(anaDugme);
      await tester.pump();
      expect(tester.widget<FilledButton>(anaDugme).onPressed, isNull);
      bekleyen.complete();
      await tester.pumpAndSettle();
      expect(find.byType(TeklifFormuScreen), findsNothing);
    });

    testWidgets(
      'G11 form açıkken ihale kapanırsa nedeni yazar, yazılanlar durur',
      (tester) async {
        const mesaj =
            'Teklif yalnızca ihale açıkken verilebilir, değiştirilebilir veya geri çekilebilir.';
        await formuAc(tester);
        await doldur(tester);
        sahte.teklif.yazmaHatasi = const KuralHatasi(mesaj);
        await tester.bas(anaDugme);
        expect(find.text(mesaj), findsOneWidget);
        expect(find.text('48,50'), findsOneWidget);
        expect(find.text(toplam), findsOneWidget);
      },
    );

    testWidgets('G13 verilmiş teklif dolu açılır ve güncellenir', (
      tester,
    ) async {
      sahte.urun.koy('Steril eldiven');
      final ihale = sahte.ihale.koy('Eldiven Alımı', sartlar: _sartlar);
      sahte.teklif.koy(
        ihale,
        birimFiyatKurus: 125005,
        teslimGunu: 15,
        aciklama: 'İlk teklif.',
        yanitlar: const [
          (karsiliyor: true, aciklama: ''),
          (karsiliyor: false, aciklama: 'Kutuda 100 çift.'),
        ],
      );
      await ac(tester, Rol.firma, formAdresi);
      for (final metin in [
        'Teklifimi düzenle',
        '1250,05',
        '15',
        'İlk teklif.',
        'Kutuda 100 çift.',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
      }
      expect(
        tester
            .widgetList<RadioGroup<bool>>(find.byType(RadioGroup<bool>))
            .map((grup) => grup.groupValue),
        [true, false],
      );

      await tester.yaz('Birim fiyat', '48,50');
      await tester.bas(dugme('Teklifi güncelle'));
      expect(sahte.teklif.taslak?.birimFiyatKurus, 4850);
      expect(sahte.teklif.taslak?.yanitlar.last.karsiliyor, isFalse);
      expect(ihale.teklifSayisi, 1);
      expect(find.text('Teklifiniz güncellendi.'), findsOneWidget);
    });

    testWidgets('geri çekmeden önce sorulur, yeni teklifte bu düğme yoktur', (
      tester,
    ) async {
      await formuAc(tester);
      expect(find.text('Teklifi geri çek'), findsNothing);
      await tester.pumpWidget(const SizedBox());

      final ihale = sahte.ihale.kayitlar.single;
      sahte.teklif.koy(ihale);
      await ac(tester, Rol.firma, formAdresi);
      await tester.bas(find.text('Teklifi geri çek'));
      expect(find.text('Teklif geri çekilsin mi?'), findsOneWidget);
      await tester.bas(find.text('Vazgeç'));
      expect(ihale.teklifSayisi, 1);

      await tester.bas(find.text('Teklifi geri çek'));
      await tester.bas(dugme('Geri çek'));
      expect(ihale.teklifSayisi, 0);
      expect(find.text('Teklifiniz geri çekildi.'), findsOneWidget);
      expect(find.byType(TeklifFormuScreen), findsNothing);
    });

    testWidgets('G10 alanda ürünü olmayan firma ürün ekler, form açılır', (
      tester,
    ) async {
      sahte.urun.koy('Santrifüj', kategori: laboratuvar);
      await formuAc(tester);
      expect(
        find.text('Teklif vermek için bu alanda ürün ekleyin.'),
        findsOneWidget,
      );
      sahte.urun.koy('Steril eldiven');
      await tester.bas(find.text('Ürün ekle'));
      expect(adres(tester), '/urunlerim/yeni');
    });

    testWidgets('G11 açık olmayan ihalede form yerine nedeni yazar', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı', durum: IhaleDurumu.kapali);
      await formuAc(tester);
      expect(
        find.textContaining('Teklif yalnızca ihale açıkken'),
        findsOneWidget,
      );
      expect(anaDugme, findsNothing);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.teklif.hata = const BaglantiHatasi();
      await formuAc(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.teklif.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(dugme('Teklifi gönder'), findsOneWidget);
    });

    group('G17 teklif aralığı', () {
      const altinda = 'Fiyatınız önerilen aralığın altında.';
      const ustunde = 'Fiyatınız önerilen aralığın üstünde.';

      testWidgets('üç toplam, birim fiyatlar ve kaynağı yazar', (tester) async {
        sahte.teklif.onerilen = aralik;
        await formuAc(tester);
        for (final metin in [
          '225.000,00 TL',
          '240.000,00 TL',
          '275.000,00 TL',
          '45,00 TL / çift',
          '48,00 TL / çift',
          '55,00 TL / çift',
          'Cerrahi eldiven için son 12 ayda kapanan ihalelerdeki 6 teklife göre hesaplandı. '
              'Bu bir öneridir, farklı bir fiyat verebilirsiniz.',
        ]) {
          expect(find.text(metin), findsOneWidget, reason: metin);
        }
      });

      testWidgets('geniş ekranda yan yana, dar ekranda alt alta dizilir', (
        tester,
      ) async {
        sahte.teklif.onerilen = aralik;
        for (final (en, yanYana) in [(800.0, true), (360.0, false)]) {
          tester.ekranBoyutu(Size(en, 900));
          await formuAc(tester);
          final alt = tester.getTopLeft(find.text('225.000,00 TL'));
          final ust = tester.getTopLeft(find.text('275.000,00 TL'));
          expect(alt.dy == ust.dy, yanYana, reason: '$en dp');
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('veri azsa sayı verilmez, fiyat uyarısı çıkmaz', (
        tester,
      ) async {
        await formuAc(tester);
        expect(
          find.text('Bu ürün için yeterli geçmiş teklif yok.'),
          findsOneWidget,
        );
        await tester.yaz('Birim fiyat', '1');
        expect(find.textContaining('önerilen aralığın'), findsNothing);
      });

      testWidgets(
        'K1 yüklenemezse form çalışır, yalnızca kart yeniden denenir',
        (tester) async {
          sahte.teklif.aralikHatasi = const BaglantiHatasi();
          await formuAc(tester);
          expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
          await doldur(tester);
          sahte.teklif
            ..aralikHatasi = null
            ..onerilen = aralik;
          await tester.bas(find.text('Yeniden dene'));
          expect(find.text('240.000,00 TL'), findsOneWidget);
          expect(find.text('48,50'), findsOneWidget);
          await tester.bas(dugme('Teklifi gönder'));
          expect(sahte.teklif.taslak, isNotNull);
        },
      );

      testWidgets('aralık dışındaki fiyat uyarır ama gönderilir', (
        tester,
      ) async {
        sahte.teklif.onerilen = aralik;
        await formuAc(tester);
        for (final (fiyat, uyari) in [
          ('44,99', altinda),
          ('45', null),
          ('55', null),
          ('55,01', ustunde),
        ]) {
          await tester.yaz('Birim fiyat', fiyat);
          for (final metin in [altinda, ustunde]) {
            expect(
              find.text(metin),
              metin == uyari ? findsOneWidget : findsNothing,
              reason: '$fiyat: $metin',
            );
          }
        }
        await doldur(tester, fiyat: '10');
        await tester.bas(dugme('Teklifi gönder'));
        expect(sahte.teklif.taslak?.birimFiyatKurus, 1000);
      });
    });

    ekranKurallari('E21', (tester) async {
      sahte.teklif.onerilen = aralik;
      await formuAc(tester, sartlar: _sartlar);
      await doldur(tester, fiyat: '10000000');
    });
  });

  group('E22 Tekliflerim', () {
    Future<void> sekmeyiAc(WidgetTester tester) async {
      await ac(tester, Rol.firma, '/profil');
      await tester.geri();
      await tester.bas(
        find.widgetWithText(NavigationDestination, 'Tekliflerim'),
      );
    }

    Future<void> sekme(WidgetTester tester, String ad) =>
        tester.bas(find.widgetWithText(Tab, ad));

    void dortTeklif() {
      for (final (baslik, durum, sonuc) in [
        ('Açık ihale', IhaleDurumu.acik, TeklifSonucu.bekliyor),
        ('İptal ihale', IhaleDurumu.iptal, TeklifSonucu.bekliyor),
        ('Kazanılan ihale', IhaleDurumu.kapali, TeklifSonucu.kazandi),
        ('Kaybedilen ihale', IhaleDurumu.kapali, TeklifSonucu.kaybetti),
      ]) {
        sahte.teklif.koy(sahte.ihale.koy(baslik, durum: durum), sonuc: sonuc);
      }
    }

    testWidgets('teklifler sonucuna göre üç sekmeye ayrılır', (tester) async {
      dortTeklif();
      await sekmeyiAc(tester);
      for (final (ad, beklenen) in [
        ('Bekleyen', ['Açık ihale', 'İptal ihale']),
        ('Kazanan', ['Kazanılan ihale']),
        ('Kazanamayan', ['Kaybedilen ihale']),
      ]) {
        await sekme(tester, ad);
        expect(
          [
            for (final kart in tester.widgetList<TeklifKarti>(
              find.byType(TeklifKarti),
            ))
              kart.baslik,
          ],
          beklenen,
          reason: ad,
        );
      }
    });

    testWidgets('kartta kurum, fiyat, toplam, son tarih ve sonuç yazar', (
      tester,
    ) async {
      dortTeklif();
      await sekmeyiAc(tester);
      for (final metin in [
        'Açık ihale',
        'Şehir Hastanesi',
        '48,50 TL / çift, toplam 242.500,00 TL',
        'Son tarih: 21 Şubat 2027',
        'Sonuç bekleniyor',
      ]) {
        expect(
          find.descendant(
            of: find.widgetWithText(TeklifKarti, 'Açık ihale'),
            matching: find.text(metin),
          ),
          findsOneWidget,
          reason: metin,
        );
      }
    });

    testWidgets('G19 iptal edilen ihalenin teklifi bunu söyler', (
      tester,
    ) async {
      dortTeklif();
      await sekmeyiAc(tester);
      final kart = find.widgetWithText(TeklifKarti, 'İptal ihale');
      Finder kartta(String metin) =>
          find.descendant(of: kart, matching: find.text(metin));
      expect(kartta('İhale iptal edildi'), findsOneWidget);
      expect(kartta('Sonuç bekleniyor'), findsNothing);
    });

    testWidgets('K1 teklif yoksa ihalelere gidilir, boş sekme bunu yazar', (
      tester,
    ) async {
      await sekmeyiAc(tester);
      expect(find.text('Henüz teklif vermediniz.'), findsOneWidget);
      await tester.bas(find.text('İhalelere git'));
      expect(adres(tester), '/ihaleler');
      await tester.pumpWidget(const SizedBox());

      sahte.teklif.koy(sahte.ihale.koy('Açık ihale'));
      await sekmeyiAc(tester);
      await sekme(tester, 'Kazanan');
      expect(find.text('Kazanan teklifiniz henüz yok.'), findsOneWidget);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      dortTeklif();
      sahte.teklif.hata = const BaglantiHatasi();
      await sekmeyiAc(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.teklif.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.byType(TeklifKarti), findsNWidgets(2));
    });

    testWidgets('geri çekilen teklif listeden kalkar', (tester) async {
      dortTeklif();
      await sekmeyiAc(tester);
      await tester.bas(find.text('Açık ihale'));
      expect(adres(tester), '/teklifler/teklif-1');
      await tester.bas(find.text('Geri çek'));
      await tester.bas(dugme('Geri çek'));
      expect(adres(tester), '/tekliflerim');
      expect(find.text('Açık ihale'), findsNothing);
      expect(find.text('İptal ihale'), findsOneWidget);
    });

    ekranKurallari('E22', (tester) async {
      dortTeklif();
      await sekmeyiAc(tester);
    });
  });

  group('E23 Teklif Detayı', () {
    const detayAdresi = '/teklifler/teklif-1';

    void teklifKoy({
      IhaleDurumu durum = IhaleDurumu.acik,
      bool guncellendi = false,
      String firmaId = 'firma-1',
    }) {
      sahte.urun.koy('Steril eldiven');
      sahte.teklif.koy(
        sahte.ihale.koy('Eldiven Alımı', durum: durum, sartlar: _sartlar),
        firmaId: firmaId,
        aciklama: 'Kutuda 50 çift.',
        yanitlar: const [
          (karsiliyor: true, aciklama: ''),
          (karsiliyor: false, aciklama: 'Kutuda 100 çift.'),
        ],
        guncellendi: guncellendi,
      );
    }

    testWidgets('bütün alanlar, şart yanıtları ve zamanlar görünür', (
      tester,
    ) async {
      tester.ekranBoyutu(const Size(360, 1600));
      teklifKoy(guncellendi: true);
      await ac(tester, Rol.firma, detayAdresi);
      for (final metin in [
        'Eldiven Alımı',
        'Şehir Hastanesi',
        'Işık Medikal',
        'Steril eldiven',
        '5.000 çift',
        '48,50 TL / çift',
        '242.500,00 TL',
        '10 gün',
        '5 Ocak 2027 09:30',
        '6 Ocak 2027 09:30',
        'Kutuda 50 çift.',
        '1. Steril olmalı.',
        'Karşılıyor',
        '2. Kutuda 50 çift olmalı.',
        'Karşılamıyor',
        'Kutuda 100 çift.',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
      }
    });

    testWidgets('değişmemiş teklifte güncellenme zamanı yazmaz', (
      tester,
    ) async {
      teklifKoy();
      await ac(tester, Rol.firma, detayAdresi);
      expect(find.text('Verildi'), findsOneWidget);
      expect(find.text('Güncellendi'), findsNothing);
    });

    testWidgets('G11 düğmeler yalnızca sahibinde ve ihale açıkken görünür', (
      tester,
    ) async {
      for (final (rol, durum, firmaId, gorunur) in [
        (Rol.firma, IhaleDurumu.acik, 'firma-1', true),
        (Rol.firma, IhaleDurumu.acik, 'firma-2', false),
        (Rol.firma, IhaleDurumu.kapali, 'firma-1', false),
        (Rol.firma, IhaleDurumu.iptal, 'firma-1', false),
        (Rol.kurum, IhaleDurumu.kapali, 'firma-1', false),
        (Rol.denetci, IhaleDurumu.kapali, 'firma-1', false),
      ]) {
        sahte = Sahte();
        teklifKoy(durum: durum, firmaId: firmaId);
        await ac(tester, rol, detayAdresi);
        for (final ad in ['Düzenle', 'Geri çek']) {
          expect(
            find.text(ad),
            gorunur ? findsOneWidget : findsNothing,
            reason: '${rol.ad}, ${durum.ad}, $firmaId: $ad',
          );
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('G14 görülemeyen teklif yetkiden söz etmeden bulunamaz', (
      tester,
    ) async {
      await ac(tester, Rol.firma, '/teklifler/baskasinin-teklifi');
      expect(find.text('Teklif bulunamadı.'), findsOneWidget);
      expect(find.textContaining('etki'), findsNothing);
    });

    testWidgets('düzenlenen teklif açık sayfada yenilenir', (tester) async {
      teklifKoy();
      await ac(tester, Rol.firma, detayAdresi);
      await tester.bas(dugme('Düzenle'));
      await tester.yaz('Birim fiyat', '50');
      await tester.bas(dugme('Teklifi güncelle'));
      expect(adres(tester), detayAdresi);
      expect(find.text('50,00 TL / çift'), findsOneWidget);
      expect(find.text('Güncellendi'), findsOneWidget);
    });

    testWidgets('formdan geri çekilince detay da kapanır', (tester) async {
      teklifKoy();
      await ac(tester, Rol.firma, detayAdresi);
      await tester.bas(dugme('Düzenle'));
      await tester.bas(find.text('Teklifi geri çek'));
      await tester.bas(dugme('Geri çek'));
      expect(adres(tester), '/ana-sayfa');
      expect(find.text('Teklifiniz geri çekildi.'), findsOneWidget);
      expect(find.text('Teklif bulunamadı.'), findsNothing);
    });

    testWidgets('geri çekilemezse nedeni yazar, sayfa açık kalır', (
      tester,
    ) async {
      teklifKoy();
      await ac(tester, Rol.firma, detayAdresi);
      sahte.teklif.yazmaHatasi = const BaglantiHatasi();
      await tester.bas(find.text('Geri çek'));
      await tester.bas(dugme('Geri çek'));
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(adres(tester), detayAdresi);
      expect(
        tester.widget<FilledButton>(dugme('Düzenle')).onPressed,
        isNotNull,
      );
    });

    testWidgets('ihaleye gidilir, aşağı çekince yeniden okunur', (
      tester,
    ) async {
      teklifKoy();
      await ac(tester, Rol.firma, detayAdresi);
      sahte.teklif.hata = const BaglantiHatasi();
      await tester.asagiCek();
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.teklif.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      await tester.bas(find.text('İhaleyi aç'));
      expect(adres(tester), _ihale);
    });

    ekranKurallari('E23', (tester) async {
      teklifKoy(guncellendi: true);
      await ac(tester, Rol.firma, detayAdresi);
    });
  });

  /// İki firmanın teklif verdiği kapanmış ihale. Ucuz olan yavaş teslim eder.
  void kapananIhale() {
    final ihale = sahte.ihale.koy(
      'Eldiven Alımı',
      durum: IhaleDurumu.kapali,
      sartlar: _sartlar,
    );
    sahte.teklif
      ..koy(
        ihale,
        firmaAdi: 'Hızlı Medikal',
        birimFiyatKurus: 5200,
        teslimGunu: 5,
      )
      ..koy(
        ihale,
        firmaId: 'firma-2',
        firmaAdi: 'Ucuz Medikal',
        teslimGunu: 20,
        yanitlar: const [
          (karsiliyor: true, aciklama: ''),
          (karsiliyor: false, aciklama: ''),
        ],
      );
  }

  group('E17 Gelen Teklifler', () {
    const listeAdresi = '$_ihale/teklifler';

    List<String> firmalar(WidgetTester tester) => [
      for (final kart in tester.widgetList<TeklifKarti>(
        find.byType(TeklifKarti),
      ))
        kart.baslik,
    ];
    Finder kartta(String firma, Finder oge) => find.descendant(
      of: find.widgetWithText(TeklifKarti, firma),
      matching: oge,
    );

    for (final (durum, mesaj) in [
      (IhaleDurumu.yakinda, 'Teklifler 22 Şubat 2027 günü açılacak.'),
      (IhaleDurumu.acik, 'Teklifler 22 Şubat 2027 günü açılacak.'),
      (IhaleDurumu.iptal, 'İhale iptal edildiği için teklifler açılmaz.'),
    ]) {
      testWidgets('G15 G19 ${durum.ad} ihalede liste istenmez, nedeni yazar', (
        tester,
      ) async {
        sahte.teklif.koy(sahte.ihale.koy('Eldiven Alımı', durum: durum));
        await ac(tester, Rol.kurum, listeAdresi);
        expect(find.text(mesaj), findsOneWidget);
        expect(sahte.teklif.listeIstekleri, isEmpty);
        expect(find.byType(TeklifKarti), findsNothing);
      });
    }

    testWidgets('açılış günü ay ve yıl sonunda da doğrudur', (tester) async {
      sahte.ihale.koy('Eldiven Alımı', kalanGun: 333);
      await ac(tester, Rol.kurum, listeAdresi);
      // 31 Aralık 2027 son gündür.
      expect(find.text('Teklifler 1 Ocak 2028 günü açılacak.'), findsOneWidget);
    });

    testWidgets('G15 başka kurum, teklif yokmuş sanmaz', (tester) async {
      sahte.ihale.koy(
        'Eldiven Alımı',
        kurumId: 'kurum-2',
        durum: IhaleDurumu.kapali,
      );
      await ac(tester, Rol.kurum, listeAdresi);
      expect(
        find.text('Teklifleri yalnızca ihaleyi açan kurum görebilir.'),
        findsOneWidget,
      );
      expect(find.text('Kazananı seç'), findsNothing);
    });

    testWidgets('teklif verilmeden kapanan ihalede kazanan seçilmez', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı', durum: IhaleDurumu.kapali);
      await ac(tester, Rol.kurum, listeAdresi);
      expect(find.text('Bu ihaleye teklif verilmedi.'), findsOneWidget);
      expect(find.text('Kazananı seç'), findsNothing);
    });

    testWidgets('fiyata göre sıralı açılır, teslim süresine çevrilir', (
      tester,
    ) async {
      kapananIhale();
      await ac(tester, Rol.kurum, listeAdresi);
      expect(firmalar(tester), ['Ucuz Medikal', 'Hızlı Medikal']);
      await tester.bas(find.text('Teslim süresi'));
      expect(firmalar(tester), ['Hızlı Medikal', 'Ucuz Medikal']);
      // Etiket sıraya değil, fiyata bağlıdır.
      expect(
        kartta('Ucuz Medikal', find.text('En düşük fiyat')),
        findsOneWidget,
      );
      expect(find.text('En düşük fiyat'), findsOneWidget);
    });

    testWidgets('kartta fiyat, toplam, teslim ve şart özeti yazar', (
      tester,
    ) async {
      kapananIhale();
      await ac(tester, Rol.kurum, listeAdresi);
      for (final (firma, metin) in [
        ('Ucuz Medikal', '48,50 TL / çift, toplam 242.500,00 TL'),
        ('Ucuz Medikal', 'Teslim süresi: 20 gün'),
        ('Ucuz Medikal', "2 şarttan 1'ini karşılıyor"),
        ('Hızlı Medikal', '52,00 TL / çift, toplam 260.000,00 TL'),
        ('Hızlı Medikal', 'Bütün şartları karşılıyor'),
      ]) {
        expect(
          kartta(firma, find.text(metin)),
          findsOneWidget,
          reason: '$firma: $metin',
        );
      }
      await tester.bas(find.text('Ucuz Medikal'));
      expect(adres(tester), '/teklifler/teklif-2');
    });

    testWidgets('G25 denetçi aynı listeyi düğmesiz görür', (tester) async {
      kapananIhale();
      await ac(tester, Rol.denetci, listeAdresi);
      expect(firmalar(tester), hasLength(2));
      expect(find.text('Kazananı seç'), findsNothing);
    });

    testWidgets('G16 seçimden sonra kazanan işaretli, gerekçe üsttedir', (
      tester,
    ) async {
      kapananIhale();
      await sahte.teklif.kazananSec(
        'ihale-1',
        teklifId: 'teklif-1',
        gerekce: 'En kısa teslim süresi.',
      );
      await ac(tester, Rol.kurum, listeAdresi);
      expect(find.textContaining('En kısa teslim süresi.'), findsOneWidget);
      expect(find.textContaining('22 Şubat 2027 14:30'), findsOneWidget);
      expect(
        kartta('Hızlı Medikal', find.byType(KazananEtiketi)),
        findsOneWidget,
      );
      expect(find.byType(KazananEtiketi), findsOneWidget);
      expect(dugme('Kazananı seç'), findsNothing);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      kapananIhale();
      sahte.teklif.hata = const BaglantiHatasi();
      await ac(tester, Rol.kurum, listeAdresi);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(dugme('Kazananı seç'), findsNothing);
      sahte.teklif.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(firmalar(tester), hasLength(2));
    });

    ekranKurallari('E17', (tester) async {
      kapananIhale();
      await ac(tester, Rol.kurum, listeAdresi);
    });
  });

  group('E18 Kazanan Seçimi', () {
    const secimAdresi = '$_ihale/kazanan';
    const gerekce = 'Şartları karşılayan en düşük fiyat.';

    Future<void> doldur(WidgetTester tester) async {
      await tester.bas(find.text('Ucuz Medikal'));
      await tester.yaz('Gerekçe', '  $gerekce  ');
    }

    testWidgets('G16 teklif ve 10-500 karakter gerekçe olmadan gönderilmez', (
      tester,
    ) async {
      kapananIhale();
      await ac(tester, Rol.kurum, secimAdresi);
      await tester.bas(anaDugme);
      expect(find.text('Kazanan teklifi seçin.'), findsOneWidget);
      expect(
        find.text('Gerekçe 10 ile 500 karakter arasında olmalı.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(sahte.teklif.secim, isNull);
    });

    testWidgets('G16 onay firma adını ve geri dönülemeyeceğini söyler', (
      tester,
    ) async {
      kapananIhale();
      await ac(tester, Rol.kurum, secimAdresi);
      await doldur(tester);
      await tester.bas(anaDugme);
      expect(find.text('Ucuz Medikal kazansın mı?'), findsOneWidget);
      expect(find.text('Bu seçim değiştirilemez.'), findsOneWidget);

      await tester.bas(find.text('Vazgeç'));
      expect(sahte.teklif.secim, isNull);
      expect(adres(tester), secimAdresi);
    });

    testWidgets('onaylanınca Gelen Tekliflere dönülür, kazanan işaretlidir', (
      tester,
    ) async {
      kapananIhale();
      await ac(tester, Rol.kurum, '$_ihale/teklifler');
      await tester.bas(dugme('Kazananı seç'));
      await doldur(tester);
      await tester.bas(anaDugme);
      await tester.bas(dugme('Kazananı seç').last);
      expect(sahte.teklif.secim, (teklifId: 'teklif-2', gerekce: gerekce));
      expect(adres(tester), '$_ihale/teklifler');
      expect(find.text('Kazanan seçildi.'), findsOneWidget);
      expect(find.byType(KazananEtiketi), findsOneWidget);
      expect(dugme('Kazananı seç'), findsNothing);
    });

    testWidgets('İhale Detayından seçilince de Gelen Teklifler açılır', (
      tester,
    ) async {
      kapananIhale();
      await ac(tester, Rol.kurum, _ihale);
      await tester.bas(dugme('Kazananı seç'));
      await doldur(tester);
      await tester.bas(anaDugme);
      await tester.bas(dugme('Kazananı seç').last);
      expect(adres(tester), '$_ihale/teklifler');

      await tester.geri();
      expect(adres(tester), _ihale);
      expect(find.text('Kazananı seç'), findsNothing);
    });

    testWidgets('kaydedilemezse nedeni yazar, seçim ve gerekçe durur', (
      tester,
    ) async {
      kapananIhale();
      await ac(tester, Rol.kurum, secimAdresi);
      await doldur(tester);
      sahte.teklif.yazmaHatasi = const BaglantiHatasi();
      await tester.bas(anaDugme);
      await tester.bas(dugme('Kazananı seç').last);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(find.textContaining(gerekce), findsOneWidget);
    });

    testWidgets('G16 seçilmiş, açık veya başkasının ihalesinde form açılmaz', (
      tester,
    ) async {
      kapananIhale();
      sahte.ihale
        ..kayitlar.single.sonucSecildi = true
        ..koy('Açık ihale')
        ..koy('Başkasının', kurumId: 'kurum-2', durum: IhaleDurumu.kapali);
      for (final id in [1, 2, 3]) {
        await ac(tester, Rol.kurum, '/ihaleler/ihale-$id/kazanan');
        expect(
          find.text('Bu ihale için kazanan seçilemez.'),
          findsOneWidget,
          reason: 'ihale-$id',
        );
        expect(anaDugme, findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    ekranKurallari('E18', (tester) async {
      kapananIhale();
      await ac(tester, Rol.kurum, secimAdresi);
    });
  });
}
