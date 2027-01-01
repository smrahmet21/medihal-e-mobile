import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/islem_kaydi.dart';
import 'package:medihale_mobil/models/rol.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() {
    sahte = Sahte()
      ..auth.kullaniciId = 'denetci'
      ..hesap(Rol.denetci);
  });

  Future<void> ac(WidgetTester tester) async {
    await sahte.ac(tester);
    await tester.git('/denetim/kayitlar');
  }

  Future<void> islemSec(WidgetTester tester, String ad) async {
    await tester.bas(find.byType(DropdownButtonFormField<String?>));
    // Menü uzundur, görünmeyen seçenekler kaydırılmadan çizilmez.
    final menu = find.byType(Scrollable).last;
    final secenek = find.descendant(of: menu, matching: find.text(ad));
    await tester.scrollUntilVisible(secenek, 100, scrollable: menu);
    await tester.bas(secenek);
  }

  Finder satir(String islemAdi) => find.widgetWithText(ListTile, islemAdi);

  group('E29 İşlem Kayıtları', () {
    testWidgets('günlere ayrılır; işlem, açıklama, saat ve kişi yazar', (
      tester,
    ) async {
      sahte.kayit
        ..koy('ihale.iptal', aciklama: 'Eldiven Alımı ihalesini iptal etti.')
        ..koy(
          'hesap.onayla',
          yapan: 'Ali Kaya',
          zaman: DateTime(2027, 1, 3, 9),
        );
      await ac(tester);
      expect(find.text('4 Ocak 2027'), findsOneWidget);
      expect(find.text('3 Ocak 2027'), findsOneWidget);
      expect(satir('İhale iptal edildi'), findsOneWidget);
      expect(
        find.text('Eldiven Alımı ihalesini iptal etti.\n14:30, Ayşe Yılmaz'),
        findsOneWidget,
      );
      expect(satir('Hesap onaylandı'), findsOneWidget);
      expect(find.textContaining('09:00, Ali Kaya'), findsOneWidget);
    });

    testWidgets('ihalenin kaydı ihaleyi açar, diğerine dokunulmaz', (
      tester,
    ) async {
      sahte.ihale.koy('Eldiven Alımı');
      sahte.kayit
        ..koy('ihale.ekle', ihaleId: 'ihale-1')
        ..koy('ihale.sil')
        ..koy('rol.degistir');
      await ac(tester);
      for (final ad in ['İhale silindi', 'Rol değiştirildi']) {
        expect(tester.widget<ListTile>(satir(ad)).onTap, isNull, reason: ad);
      }
      await tester.bas(satir('İhale açıldı'));
      expect(find.widgetWithText(AppBar, 'İhale Detayı'), findsOneWidget);
    });

    testWidgets('G22 ihale.oku kapalıysa kayıttan ihale açılmaz', (
      tester,
    ) async {
      sahte
        ..hesap(Rol.denetci, yetkiler: {Yetki.kayitOku})
        ..kayit.koy('ihale.ekle', ihaleId: 'ihale-1');
      await ac(tester);
      expect(tester.widget<ListTile>(satir('İhale açıldı')).onTap, isNull);
    });

    testWidgets('işlem türü süzülür, süzgeç temizlenir', (tester) async {
      sahte.kayit
        ..koy('ihale.ekle')
        ..koy('hesap.onayla');
      await ac(tester);
      expect(find.text('Süzgeçleri temizle'), findsNothing);

      await islemSec(tester, 'Hesap onaylandı');
      expect(sahte.kayit.istekler.last.islem, 'hesap.onayla');
      expect(satir('Hesap onaylandı'), findsOneWidget);
      expect(satir('İhale açıldı'), findsNothing);

      await tester.bas(find.text('Süzgeçleri temizle'));
      expect(satir('İhale açıldı'), findsOneWidget);
      expect(find.text('Süzgeçleri temizle'), findsNothing);
    });

    testWidgets('bütün işlem türleri seçilebilir', (tester) async {
      await ac(tester);
      final kutu = tester.widget<DropdownButton<String?>>(
        find.byType(DropdownButton<String?>),
      );
      expect(
        [for (final secenek in kutu.items!) secenek.value],
        [null, ...islemAdlari.keys],
      );
    });

    testWidgets('tarih aralığı seçilir, işlem türü süzgeci kalır', (
      tester,
    ) async {
      await ac(tester);
      await islemSec(tester, 'İhale açıldı');
      await tester.bas(find.text('Tarih aralığı'));
      // Seçici yazarak doldurma kipine alınır, takvimde ay aramak gerekmez.
      await tester.bas(find.byIcon(Icons.edit_outlined));
      final alanlar = find.descendant(
        of: find.byType(DateRangePickerDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(alanlar.first, '01.02.2026');
      await tester.enterText(alanlar.last, '28.02.2026');
      await tester.bas(find.text('Tamam'));

      expect(sahte.kayit.istekler.last, (
        islem: 'ihale.ekle',
        ilkGun: DateTime(2026, 2),
        sonGun: DateTime(2026, 2, 28),
      ));
      expect(find.text('1 Şubat 2026 - 28 Şubat 2026'), findsOneWidget);
    });

    testWidgets('K1 boş liste süzgeçli ve süzgeçsiz ayrı söylenir', (
      tester,
    ) async {
      await ac(tester);
      expect(find.text('Henüz işlem kaydı yok.'), findsOneWidget);
      await islemSec(tester, 'Kazanan seçildi');
      expect(find.text('Bu süzgeçlere uyan kayıt yok.'), findsOneWidget);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.kayit
        ..koy('ihale.ekle')
        ..hata = const BaglantiHatasi();
      await ac(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      sahte.kayit.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(satir('İhale açıldı'), findsOneWidget);
    });

    testWidgets('30 kayıttan sonrası kaydırınca gelir', (tester) async {
      for (var i = 1; i <= 35; i++) {
        sahte.kayit.koy('ihale.ekle', aciklama: 'Kayıt no $i');
      }
      await ac(tester);
      await tester.sonaKaydir();
      expect(find.textContaining('Kayıt no 35'), findsOneWidget);
    });
  });

  ekranKurallari('E29 İşlem Kayıtları', (tester) async {
    sahte.kayit
      ..koy(
        'hesap.askidan_cikar',
        aciklama:
            'Görüntüleme ve Ölçüm Cihazları Limited Şirketi hesabını '
            'askıdan çıkardı.',
        yapan: 'Çok Uzun Bir Ad Soyad Örneği',
        ihaleId: 'ihale-1',
      )
      ..koy('ihale.sil', zaman: DateTime(2026, 12, 31));
    await ac(tester);
    await islemSec(tester, 'Hesap askıdan çıkarıldı');
  });
}
