import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/core/tema.dart';
import 'package:medihale_mobil/models/kategori.dart';
import 'package:medihale_mobil/models/rol.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() {
    sahte = Sahte()
      ..auth.kullaniciId = 'yonetici'
      ..hesap(Rol.yonetici);
  });

  Future<void> ac(WidgetTester tester) async {
    await sahte.ac(tester);
    await tester.git('/yonetim/kategoriler');
  }

  Finder kart(String ad) => find.widgetWithText(ExpansionTile, ad);
  Finder kartta(String kategori, String metin) =>
      find.descendant(of: kart(kategori), matching: find.text(metin));

  Future<void> sec(WidgetTester tester, String etiket, String deger) async {
    await tester.bas(
      find.widgetWithText(DropdownButtonFormField<String>, etiket),
    );
    await tester.tap(find.text(deger).last);
    await tester.pumpAndSettle();
  }

  group('E28 Kategoriler ve Ürün Türleri', () {
    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.katalog.hata = const BaglantiHatasi();
      await ac(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.katalog.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(kart('Cerrahi Malzeme'), findsOneWidget);
    });

    testWidgets('K1 kategori yoksa söylenir', (tester) async {
      sahte.katalog.liste = const [];
      await ac(tester);
      expect(find.text('Henüz kategori eklenmedi.'), findsOneWidget);
    });

    testWidgets('kategori açılınca ürün türleri ve birimleri görünür', (
      tester,
    ) async {
      await ac(tester);
      expect(kartta('Cerrahi Malzeme', '3 ürün türü'), findsOneWidget);
      expect(find.text('Cerrahi eldiven'), findsNothing);

      await tester.bas(find.text('Cerrahi Malzeme'));
      expect(kartta('Cerrahi Malzeme', 'Cerrahi eldiven'), findsOneWidget);
      expect(kartta('Cerrahi Malzeme', 'Birimi: çift'), findsOneWidget);
      expect(find.text('Biyokimya kiti'), findsNothing);
    });

    testWidgets('pasif kayıtlar yazıyla belirtilir', (tester) async {
      await ac(tester);
      expect(kartta('Eski Kategori', 'Pasif'), findsOneWidget);
      expect(kartta('Cerrahi Malzeme', 'Pasif'), findsNothing);
      await tester.bas(find.text('Cerrahi Malzeme'));
      final pasifTuru = find.widgetWithText(ListTile, 'Eski ürün türü').last;
      expect(
        find.descendant(of: pasifTuru, matching: find.text('Pasif')),
        findsOneWidget,
      );
    });
  });

  group('E28 kategori formu', () {
    testWidgets('boş form gönderilmez, her alan kendi hatasını gösterir', (
      tester,
    ) async {
      await ac(tester);
      await tester.bas(find.text('Kategori ekle'));
      await tester.bas(find.text('Kategoriyi kaydet'));
      expect(
        find.text('Kategori adı 2 ile 40 karakter arasında olmalı.'),
        findsOneWidget,
      );
      expect(find.text('Listeden bir renk seçin.'), findsOneWidget);
      expect(sahte.katalog.liste, hasLength(3));
    });

    testWidgets('eklenen kategori listede ve ihale formunda hemen görünür', (
      tester,
    ) async {
      await ac(tester);
      await tester.bas(find.text('Kategori ekle'));
      await tester.yaz('Kategori adı', '  Görüntüleme ');
      await sec(tester, 'Renk', 'Mavi');
      await tester.bas(find.text('Kategoriyi kaydet'));
      expect(find.text('Kategori kaydedildi.'), findsOneWidget);
      expect(kartta('Görüntüleme', 'Ürün türü yok'), findsOneWidget);
      final yeni = sahte.katalog.liste.last;
      expect((yeni.ad, yeni.renk), ('Görüntüleme', '#1F5A9C'));

      await tester.bas(find.text('Görüntüleme'));
      await tester.bas(kartta('Görüntüleme', 'Ürün türü ekle'));
      await tester.yaz('Ürün türü adı', 'Röntgen filmi');
      await sec(tester, 'Birim', 'kutu');
      await tester.bas(find.text('Ürün türünü kaydet'));
      expect(kartta('Görüntüleme', '1 ürün türü'), findsOneWidget);

      // Aynı telefonda kurum girince uygulama yeniden başlatılmadan görür.
      sahte
        ..auth.disaridanKapat()
        ..hesap(Rol.kurum);
      await tester.pumpAndSettle();
      await tester.yaz('E-posta', 'kurum1@ornek.test');
      await tester.yaz('Şifre', 'deneme-sifresi');
      await tester.bas(anaDugme);
      await tester.git('/ihalelerim/yeni');
      await tester.bas(find.byType(DropdownButtonFormField<int>).first);
      expect(find.text('Görüntüleme'), findsWidgets);
    });

    testWidgets('düzenleme formu dolu açılır, yalnızca değişen değişir', (
      tester,
    ) async {
      await ac(tester);
      await tester.bas(find.text('Laboratuvar'));
      await tester.bas(kartta('Laboratuvar', 'Kategoriyi düzenle'));
      expect(find.text('Mor'), findsOneWidget);
      await tester.yaz('Kategori adı', 'Laboratuvar Malzemesi');
      await tester.bas(find.text('Kategoriyi kaydet'));
      expect(kart('Laboratuvar Malzemesi'), findsOneWidget);
      final kategori = sahte.katalog.liste.singleWhere((k) => k.id == 2);
      expect((kategori.renk, kategori.aktif), ('#6A3F9C', true));
    });

    testWidgets('aynı adlı kategoride sunucunun mesajı görünür, form kalır', (
      tester,
    ) async {
      const mesaj = 'Bu adda bir kategori zaten var.';
      sahte.katalog.yazmaHatasi = const KuralHatasi(mesaj);
      await ac(tester);
      await tester.bas(find.text('Kategori ekle'));
      await tester.yaz('Kategori adı', 'Laboratuvar');
      await sec(tester, 'Renk', 'Mavi');
      await tester.bas(find.text('Kategoriyi kaydet'));
      expect(find.text(mesaj), findsOneWidget);
      expect(alan('Kategori adı'), findsOneWidget);
    });

    testWidgets('paletteki renkler adıyla seçilir', (tester) async {
      await ac(tester);
      await tester.bas(find.text('Kategori ekle'));
      await tester.bas(
        find.widgetWithText(DropdownButtonFormField<String>, 'Renk'),
      );
      for (final ad in Renkler.kategoriler.values) {
        expect(find.text(ad), findsWidgets, reason: ad);
      }
    });

    testWidgets('paletten çıkmış renk formu bozmaz', (tester) async {
      sahte.katalog.liste = const [
        Kategori(id: 9, ad: 'Eski', renk: '#123456', gorsel: null, aktif: true),
      ];
      await ac(tester);
      await tester.bas(find.text('Eski'));
      await tester.bas(find.text('Kategoriyi düzenle'));
      expect(find.text('Şimdiki renk'), findsOneWidget);
      await tester.bas(find.text('Kategoriyi kaydet'));
      expect(sahte.katalog.liste.single.renk, '#123456');
    });

    testWidgets('pasif yapmadan önce sorulur, geri açarken sorulmaz', (
      tester,
    ) async {
      await ac(tester);
      await tester.bas(find.text('Laboratuvar'));
      await tester.bas(kartta('Laboratuvar', 'Kategoriyi düzenle'));
      await tester.bas(find.text('Pasif yap'));
      expect(find.textContaining('“Laboratuvar”'), findsOneWidget);
      await tester.bas(find.text('Vazgeç'));
      expect(kartta('Laboratuvar', 'Pasif'), findsNothing);

      await tester.bas(find.text('Pasif yap'));
      await tester.bas(find.widgetWithText(FilledButton, 'Pasif yap'));
      expect(find.text('Kategori pasif yapıldı.'), findsOneWidget);
      expect(kartta('Laboratuvar', 'Pasif'), findsOneWidget);

      await tester.bas(kartta('Laboratuvar', 'Kategoriyi düzenle'));
      await tester.bas(find.text('Aktif yap'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(kartta('Laboratuvar', 'Pasif'), findsNothing);
    });
  });

  group('E28 ürün türü formu', () {
    Future<void> duzenle(WidgetTester tester, String ad) async {
      await ac(tester);
      await tester.bas(find.text('Cerrahi Malzeme'));
      await tester.bas(find.text(ad));
    }

    testWidgets('boş form gönderilmez', (tester) async {
      await ac(tester);
      await tester.bas(find.text('Cerrahi Malzeme'));
      await tester.bas(kartta('Cerrahi Malzeme', 'Ürün türü ekle'));
      await tester.bas(find.text('Ürün türünü kaydet'));
      expect(
        find.text('Ürün türü adı 2 ile 60 karakter arasında olmalı.'),
        findsOneWidget,
      );
      expect(find.text('Listeden bir birim seçin.'), findsOneWidget);
    });

    testWidgets('ad ve birim değişir, kategori değişmez', (tester) async {
      await duzenle(tester, 'Cerrahi makas');
      expect(find.text('Kategori: Cerrahi Malzeme'), findsOneWidget);
      expect(find.textContaining('eski ihalelerin miktarı'), findsOneWidget);
      await tester.yaz('Ürün türü adı', 'Çelik makas');
      await sec(tester, 'Birim', 'kutu');
      await tester.bas(find.text('Ürün türünü kaydet'));
      expect(find.text('Ürün türü kaydedildi.'), findsOneWidget);
      final tur = sahte.katalog.turler.singleWhere((t) => t.id == makas.id);
      expect((tur.ad, tur.birim, tur.kategoriId), ('Çelik makas', 'kutu', 1));
      expect(find.text('Çelik makas'), findsOneWidget);
    });

    testWidgets('pasif yapılan tür ihale formunda çıkmaz', (tester) async {
      await duzenle(tester, 'Cerrahi makas');
      await tester.bas(find.text('Pasif yap'));
      await tester.bas(find.widgetWithText(FilledButton, 'Pasif yap'));
      expect(find.text('Ürün türü pasif yapıldı.'), findsOneWidget);
      expect(
        sahte.katalog.turler.singleWhere((t) => t.id == makas.id).aktif,
        isFalse,
      );
    });
  });

  testWidgets('adı değişen kategori ihale listesinde de değişir', (
    tester,
  ) async {
    await sahte.ac(tester);
    await tester.bas(find.text('İhaleler'));
    final once = sahte.ihale.aramalar.length;
    await tester.git('/yonetim/kategoriler');
    await tester.bas(find.text('Laboratuvar'));
    await tester.bas(kartta('Laboratuvar', 'Kategoriyi düzenle'));
    await tester.bas(find.text('Kategoriyi kaydet'));
    await tester.geri();
    expect(sahte.ihale.aramalar.length, greaterThan(once));
  });

  ekranKurallari('E28 Kategoriler ve Ürün Türleri', (tester) async {
    await ac(tester);
    await tester.bas(find.text('Cerrahi Malzeme'));
  });

  ekranKurallari('E28 kategori formu', (tester) async {
    await ac(tester);
    await tester.bas(find.text('Laboratuvar'));
    await tester.bas(find.text('Kategoriyi düzenle'));
  });

  ekranKurallari('E28 ürün türü formu', (tester) async {
    await ac(tester);
    await tester.bas(find.text('Cerrahi Malzeme'));
    await tester.bas(find.text('Cerrahi makas'));
  });
}
