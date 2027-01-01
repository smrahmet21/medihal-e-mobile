import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/widgets/urun_karti.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() {
    sahte = Sahte()
      ..auth.kullaniciId = 'firma1'
      ..hesap(Rol.firma);
  });

  Future<void> ac(WidgetTester tester, String adres) async {
    await sahte.ac(tester);
    await tester.git(adres);
  }

  final kategoriAlani = find.byType(DropdownButtonFormField<int>);
  Finder kart(String ad) => find.widgetWithText(UrunKarti, ad);

  Future<void> kategoriSec(WidgetTester tester, String ad) async {
    await tester.bas(kategoriAlani);
    await tester.tap(find.text(ad).last);
    await tester.pumpAndSettle();
  }

  group('E19 Ürünlerim', () {
    testWidgets('K1 yüklenirken gösterge, gelince ürünler görünür', (
      tester,
    ) async {
      final bekleyen = sahte.urun.bekleyen = Completer<void>();
      sahte.urun.koy('Steril eldiven');
      // İhale listesi olmayan ana sayfa ürünleri okumaz, ilk okuyan bu ekran olur.
      sahte.hesap(Rol.firma, yetkiler: {Yetki.urunYaz});
      await sahte.ac(tester);
      tester.yonlendirici.push<void>('/urunlerim').ignore();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      bekleyen.complete();
      await tester.pumpAndSettle();
      expect(kart('Steril eldiven'), findsOneWidget);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.urun
        ..koy('Steril eldiven')
        ..hata = const BaglantiHatasi();
      await ac(tester, '/urunlerim');
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);

      sahte.urun.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(kart('Steril eldiven'), findsOneWidget);
    });

    testWidgets('K1 ürün yoksa nedeni yazar, eklemeye gidilir', (tester) async {
      await ac(tester, '/urunlerim');
      expect(
        find.text(
          'Henüz ürün eklemediniz. Teklif vermek için en az bir ürün ekleyin.',
        ),
        findsOneWidget,
      );
      await tester.bas(find.text('Ürün ekle'));
      expect(alan('Ürün adı'), findsOneWidget);
    });

    testWidgets('ürünler kategori başlıkları altında toplanır', (tester) async {
      sahte.urun
        ..koy('Santrifüj', kategori: laboratuvar)
        ..koy('Şırınga')
        ..koy('Çelik makas')
        ..koy('Başka firmanın ürünü', firmaId: 'firma-2');
      await ac(tester, '/urunlerim');

      final sira = [
        'Cerrahi Malzeme',
        'Çelik makas',
        'Şırınga',
        'Laboratuvar',
        'Santrifüj',
      ];
      final yerler = [
        for (final metin in sira) tester.getTopLeft(find.text(metin)).dy,
      ];
      expect(yerler, [...yerler]..sort());
      expect(find.text('2 ürün'), findsOneWidget);
      expect(find.text('Başka firmanın ürünü'), findsNothing);
    });

    testWidgets('aşağı çekince ürünler ve kategoriler yeniden okunur', (
      tester,
    ) async {
      sahte.urun.koy('Steril eldiven');
      await ac(tester, '/urunlerim/yeni');
      await tester.geri();
      await ac(tester, '/urunlerim');
      final once = sahte.katalog.okunma;

      sahte.urun.koy('Yeni gelen ürün');
      await tester.asagiCek();
      expect(kart('Yeni gelen ürün'), findsOneWidget);
      await tester.bas(find.text('Ürün ekle'));
      expect(sahte.katalog.okunma, once + 1);
    });

    testWidgets('aşağı çekince hata olursa mesajı görünür', (tester) async {
      sahte.urun.koy('Steril eldiven');
      await ac(tester, '/urunlerim');
      sahte.urun.hata = const BaglantiHatasi();
      await tester.asagiCek();
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('E20 Ürün ekle', () {
    testWidgets('boş form gönderilmez, her alan kendi hatasını gösterir', (
      tester,
    ) async {
      await ac(tester, '/urunlerim/yeni');
      await tester.bas(find.text('Ürünü kaydet'));
      for (final hata in [
        'Listeden bir kategori seçin.',
        'Ürün adı 2 ile 120 karakter arasında olmalı.',
        'Açıklama 1 ile 500 karakter arasında olmalı.',
      ]) {
        expect(find.text(hata), findsOneWidget, reason: hata);
      }
      expect(sahte.urun.urunler, isEmpty);
    });

    for (final (ad, aciklama, uygun) in [
      (1, 1, false),
      (2, 1, true),
      (120, 500, true),
      (121, 500, false),
      (120, 501, false),
    ]) {
      testWidgets(
        'ad $ad, açıklama $aciklama karakter: ${uygun ? 'kaydedilir' : 'kaydedilmez'}',
        (tester) async {
          await ac(tester, '/urunlerim/yeni');
          await kategoriSec(tester, 'Laboratuvar');
          await tester.yaz('Ürün adı', 'a' * ad);
          await tester.yaz('Açıklama', 'b' * aciklama);
          await tester.bas(find.text('Ürünü kaydet'));
          expect(sahte.urun.urunler, hasLength(uygun ? 1 : 0));
        },
      );
    }

    testWidgets('yalnızca aktif kategoriler seçilebilir', (tester) async {
      await ac(tester, '/urunlerim/yeni');
      await tester.bas(kategoriAlani);
      expect(find.text('Cerrahi Malzeme'), findsWidgets);
      expect(find.text('Laboratuvar'), findsWidgets);
      expect(find.text('Eski Kategori'), findsNothing);
    });

    testWidgets('kaydedilen ürün listede görünür', (tester) async {
      sahte.urun.koy('Steril eldiven');
      await ac(tester, '/urunlerim');
      await tester.bas(find.text('Ürün ekle'));
      await kategoriSec(tester, 'Laboratuvar');
      await tester.yaz('Ürün adı', '  Santrifüj ');
      await tester.yaz('Açıklama', ' 24 tüplük. ');
      await tester.bas(find.text('Ürünü kaydet'));

      expect(find.text('Ürün kaydedildi.'), findsOneWidget);
      expect(kart('Santrifüj'), findsOneWidget);
      final urun = sahte.urun.urunler.last;
      expect(
        (urun.firmaId, urun.kategori.id, urun.ad, urun.aciklama),
        ('firma-1', laboratuvar.id, 'Santrifüj', '24 tüplük.'),
      );
    });

    testWidgets('sunucu reddederse mesajı görünür, yazılanlar kalır', (
      tester,
    ) async {
      sahte.urun.yazmaHatasi = const YetkiHatasi();
      await ac(tester, '/urunlerim/yeni');
      await kategoriSec(tester, 'Laboratuvar');
      await tester.yaz('Ürün adı', 'Santrifüj');
      await tester.yaz('Açıklama', '24 tüplük.');
      await tester.bas(find.text('Ürünü kaydet'));
      expect(find.text(const YetkiHatasi().mesaj), findsOneWidget);
      expect(find.text('Santrifüj'), findsOneWidget);
    });

    testWidgets('K1 kategoriler okunamazsa yeniden denenir', (tester) async {
      sahte.katalog.hata = const BaglantiHatasi();
      await ac(tester, '/urunlerim/yeni');
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.katalog.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(kategoriAlani, findsOneWidget);
    });
  });

  group('E20 Ürünü düzenle', () {
    Future<void> duzenle(WidgetTester tester, String ad) async {
      await ac(tester, '/urunlerim');
      await tester.bas(kart(ad));
    }

    testWidgets('form dolu açılır, değişiklik listede görünür', (tester) async {
      sahte.urun.koy('Steril eldiven', aciklama: 'Kutuda 50 çift.');
      await duzenle(tester, 'Steril eldiven');
      expect(alan('Ürün adı'), findsOneWidget);
      expect(find.text('Cerrahi Malzeme'), findsOneWidget);
      expect(find.text('Kutuda 50 çift.'), findsOneWidget);

      await tester.yaz('Ürün adı', 'Pudrasız eldiven');
      await tester.bas(find.text('Ürünü kaydet'));
      expect(kart('Pudrasız eldiven'), findsOneWidget);
      expect(kart('Steril eldiven'), findsNothing);
    });

    testWidgets('ürünün pasif kategorisi de listede kalır', (tester) async {
      sahte.urun.koy('Eski ürün', kategori: pasifKategori);
      await duzenle(tester, 'Eski ürün');
      expect(find.text('Eski Kategori'), findsOneWidget);

      await tester.yaz('Açıklama', 'Yeni açıklama.');
      await tester.bas(find.text('Ürünü kaydet'));
      expect(sahte.urun.urunler.single.kategori.id, pasifKategori.id);
    });

    testWidgets('silmeden önce sorulur, vazgeçince silinmez', (tester) async {
      sahte.urun.koy('Steril eldiven');
      await duzenle(tester, 'Steril eldiven');
      await tester.bas(find.text('Ürünü sil'));
      expect(find.textContaining('“Steril eldiven”'), findsOneWidget);
      await tester.bas(find.text('Vazgeç'));
      expect(sahte.urun.urunler, hasLength(1));

      await tester.bas(find.text('Ürünü sil'));
      await tester.bas(find.text('Sil'));
      expect(sahte.urun.urunler, isEmpty);
      expect(find.text('Ürün silindi.'), findsOneWidget);
      expect(find.textContaining('Henüz ürün eklemediniz'), findsOneWidget);
    });

    testWidgets('silerken sayfa kapanana kadar form yerinde kalır', (
      tester,
    ) async {
      sahte.urun.koy('Steril eldiven');
      await duzenle(tester, 'Steril eldiven');
      await tester.bas(find.text('Ürünü sil'));
      await tester.tap(find.text('Sil'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.textContaining('bulunamadı'), findsNothing);
      }
    });

    testWidgets('teklifte kullanılan ürün silinemez, nedeni yazar', (
      tester,
    ) async {
      const mesaj = 'Bu ürünle verilmiş teklif var, silinemez.';
      sahte.urun
        ..koy('Steril eldiven')
        ..yazmaHatasi = const KuralHatasi(mesaj);
      await duzenle(tester, 'Steril eldiven');
      await tester.bas(find.text('Ürünü sil'));
      await tester.bas(find.text('Sil'));
      expect(find.text(mesaj), findsOneWidget);
      expect(alan('Ürün adı'), findsOneWidget);
    });

    testWidgets('listede olmayan ürün için form açılmaz', (tester) async {
      sahte.urun.koy('Başka firmanın ürünü', firmaId: 'firma-2');
      await ac(tester, '/urunlerim/urun-1');
      expect(find.textContaining('Bu ürün bulunamadı'), findsOneWidget);
      expect(find.text('Ürünü kaydet'), findsNothing);
    });
  });

  testWidgets('G22 ürün yetkisi kapalıysa ekran açılmaz', (tester) async {
    sahte.hesap(Rol.firma, yetkiler: {'ihale.oku', 'firma.oku'});
    await sahte.ac(tester);
    tester.yonlendirici.go('/urunlerim');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Ana Sayfa'), findsOneWidget);
  });

  ekranKurallari('E19 Ürünlerim, dolu', (tester) async {
    sahte.urun
      ..koy('Uzun ürün adı ' * 8, aciklama: 'Uzun açıklama. ' * 30)
      ..koy('Steril eldiven')
      ..koy('Maske')
      ..koy('Santrifüj', kategori: laboratuvar);
    await ac(tester, '/urunlerim');
  });

  ekranKurallari('E19 Ürünlerim, boş', (tester) => ac(tester, '/urunlerim'));

  ekranKurallari('E20 Ürün ekle, hatalı', (tester) async {
    await ac(tester, '/urunlerim/yeni');
    await tester.bas(find.text('Ürünü kaydet'));
  });

  ekranKurallari('E20 Ürünü düzenle, reddedilmiş', (tester) async {
    sahte.urun
      ..koy('Steril eldiven', aciklama: 'Uzun açıklama. ' * 30)
      ..yazmaHatasi = const KuralHatasi(
        'Bu ürünle verilmiş teklif var, silinemez.',
      );
    await ac(tester, '/urunlerim/urun-1');
    await tester.bas(find.text('Ürünü sil'));
    await tester.bas(find.text('Sil'));
  });
}
