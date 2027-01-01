import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/hesap_durumu.dart';
import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/repositories/kullanici_repository.dart';

import '../destek/ekran.dart';
import '../destek/sahte.dart';

void main() {
  late Sahte sahte;
  setUp(() {
    sahte = Sahte()
      ..auth.kullaniciId = 'yonetici'
      ..hesap(Rol.yonetici);
  });

  Future<void> listeAc(WidgetTester tester) async {
    await sahte.ac(tester);
    await tester.bas(find.text('Kullanıcılar'));
  }

  Future<void> detayAc(WidgetTester tester, String id) async {
    await sahte.ac(tester);
    await tester.git('/yonetim/kullanicilar/$id');
  }

  final aramaKutusu = find.widgetWithText(
    TextField,
    'Ad, kuruluş veya e-posta ara',
  );
  Finder sekme(String ad) => find.widgetWithText(Tab, ad);
  Finder dolu(String ad) => find.widgetWithText(FilledButton, ad);
  Finder cerceveli(String ad) => find.widgetWithText(OutlinedButton, ad);

  Future<void> ara(WidgetTester tester, String metin) async {
    await tester.enterText(aramaKutusu, metin);
    await tester.pumpAndSettle();
  }

  Future<void> rolSec(WidgetTester tester, String rol) async {
    await tester.bas(find.byType(DropdownButtonFormField<Rol?>));
    await tester.tap(find.text(rol).last);
    await tester.pumpAndSettle();
  }

  group('E25 Kullanıcılar', () {
    testWidgets('K1 yüklenirken gösterge, gelince hesaplar görünür', (
      tester,
    ) async {
      final bekleyen = sahte.kullanici.bekleyenListe = Completer<void>();
      sahte.kullanici.koy(Rol.kurum, kurulus: 'Şehir Hastanesi');
      await sahte.ac(tester);
      await tester.tap(find.text('Kullanıcılar'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      bekleyen.complete();
      await tester.pumpAndSettle();
      expect(find.text('Şehir Hastanesi'), findsOneWidget);
    });

    testWidgets('K1 okunamazsa hata görünür, yeniden denenir', (tester) async {
      sahte.kullanici
        ..koy(Rol.kurum, kurulus: 'Şehir Hastanesi')
        ..hata = const BaglantiHatasi();
      await listeAc(tester);
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);

      sahte.kullanici.hata = null;
      await tester.bas(find.text('Yeniden dene'));
      expect(find.text('Şehir Hastanesi'), findsOneWidget);
    });

    testWidgets('K1 her sekmenin boş durumu kendi nedenini yazar', (
      tester,
    ) async {
      await listeAc(tester);
      for (final (ad, mesaj) in [
        ('Onay bekleyen', 'Onay bekleyen hesap yok.'),
        ('Onaylı', 'Onaylı hesap yok.'),
        ('Askıda', 'Askıda hesap yok.'),
      ]) {
        await tester.bas(sekme(ad));
        expect(find.text(mesaj), findsOneWidget);
      }
    });

    testWidgets('her sekme kendi durumundaki hesapları gösterir', (
      tester,
    ) async {
      sahte.kullanici
        ..koy(Rol.kurum, kurulus: 'Bekleyen Hastane')
        ..koy(Rol.firma, kurulus: 'Bekleyen Firma')
        ..koy(Rol.kurum, kurulus: 'Onaylı Hastane', durum: HesapDurumu.onayli)
        ..koy(Rol.firma, kurulus: 'Askıdaki Firma', durum: HesapDurumu.askida);
      await listeAc(tester);

      final adlar = find.textContaining(RegExp('(Hastane|Firma)'));
      List<String> gorunen() => [
        for (final yazi in tester.widgetList<Text>(adlar))
          if (yazi.data!.contains(' ')) yazi.data!,
      ];
      expect(gorunen(), ['Bekleyen Hastane', 'Bekleyen Firma']);
      await tester.bas(sekme('Onaylı'));
      expect(gorunen(), ['Onaylı Hastane']);
      await tester.bas(sekme('Askıda'));
      expect(gorunen(), ['Askıdaki Firma']);
    });

    testWidgets('bekleyen sayısı sekmede yazar, hesap yoksa yazmaz', (
      tester,
    ) async {
      await listeAc(tester);
      expect(sekme('Onay bekleyen'), findsOneWidget);

      sahte.kullanici
        ..koy(Rol.kurum)
        ..koy(Rol.firma)
        ..koy(Rol.firma, durum: HesapDurumu.onayli);
      await tester.asagiCek();
      expect(sekme('Onay bekleyen (2)'), findsOneWidget);
    });

    testWidgets('kartta kuruluş, yetkili, e-posta, rol ve kayıt tarihi yazar', (
      tester,
    ) async {
      sahte.kullanici.koy(
        Rol.firma,
        kurulus: 'Işık Medikal',
        adSoyad: 'Ayşe Yılmaz',
        eposta: 'ayse@ornek.test',
      );
      await listeAc(tester);
      for (final metin in [
        'Işık Medikal',
        'Ayşe Yılmaz',
        'ayse@ornek.test',
        'Kayıt: 4 Ocak 2027',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
      }
      expect(
        find.descendant(of: find.byType(Card), matching: find.text('Firma')),
        findsOneWidget,
      );
    });

    testWidgets('kuruluşu olmayan denetçinin satırı bozulmaz', (tester) async {
      sahte.kullanici.koy(Rol.denetci, adSoyad: 'Ömer Öz');
      await listeAc(tester);
      expect(find.text('Ömer Öz'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Card), matching: find.text('Denetçi')),
        findsOneWidget,
      );
    });

    testWidgets('arama ve rol süzgeci birlikte çalışır, sekmede korunur', (
      tester,
    ) async {
      sahte.kullanici
        ..koy(Rol.kurum, kurulus: 'Işık Hastanesi')
        ..koy(Rol.firma, kurulus: 'Işık Medikal')
        ..koy(Rol.firma, kurulus: 'Deniz Sağlık')
        ..koy(Rol.firma, kurulus: 'Işıl Ecza', durum: HesapDurumu.onayli)
        ..koy(Rol.firma, kurulus: 'Çelik', durum: HesapDurumu.onayli);
      await listeAc(tester);

      await ara(tester, 'IŞI');
      expect(find.text('Işık Hastanesi'), findsOneWidget);
      expect(find.text('Işık Medikal'), findsOneWidget);
      expect(find.text('Deniz Sağlık'), findsNothing);

      await rolSec(tester, 'Firma');
      expect(find.text('Işık Hastanesi'), findsNothing);
      expect(find.text('Işık Medikal'), findsOneWidget);

      await tester.bas(sekme('Onaylı'));
      expect(find.text('Işıl Ecza'), findsOneWidget);
      expect(find.text('Çelik'), findsNothing);
    });

    testWidgets('sonuç yoksa süzgeçler tek düğmeyle temizlenir', (
      tester,
    ) async {
      sahte.kullanici.koy(Rol.kurum, kurulus: 'Şehir Hastanesi');
      await listeAc(tester);
      await ara(tester, 'yok');
      expect(find.text('Bu süzgeçlere uyan hesap yok.'), findsOneWidget);

      await tester.bas(find.text('Süzgeçleri temizle'));
      expect(find.text('Şehir Hastanesi'), findsOneWidget);
      expect(tester.widget<TextField>(aramaKutusu).controller!.text, isEmpty);
    });

    group('uzun liste', () {
      const sayfa = KullaniciRepository.sayfaBoyu;
      setUp(() {
        for (var i = 1; i <= sayfa + 5; i++) {
          sahte.kullanici.koy(Rol.firma, kurulus: 'Firma no $i');
        }
      });

      testWidgets('kaydırınca devamı yüklenir', (tester) async {
        await listeAc(tester);
        await tester.sonaKaydir();
        expect(find.text('Firma no ${sayfa + 5}'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });

      testWidgets('arama henüz yüklenmemiş hesabı da bulur', (tester) async {
        await listeAc(tester);
        await ara(tester, 'firma no ${sayfa + 3}');
        expect(
          find.descendant(
            of: find.byType(Card),
            matching: find.text('Firma no ${sayfa + 3}'),
          ),
          findsOneWidget,
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });

      testWidgets('devamı okunamazsa eldekiler kalır, yeniden denenir', (
        tester,
      ) async {
        sahte.kullanici.devamHatasi = const BaglantiHatasi();
        await listeAc(tester);
        await tester.sonaKaydir();
        expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
        expect(find.text('Firma no $sayfa'), findsOneWidget);

        sahte.kullanici.devamHatasi = null;
        await tester.bas(find.text('Yeniden dene'));
        await tester.sonaKaydir();
        expect(find.text('Firma no ${sayfa + 5}'), findsOneWidget);
      });
    });

    for (final rol in [Rol.kurum, Rol.firma, Rol.denetci]) {
      testWidgets('${rol.ad} hesabıyla adres Ana Sayfa\'ya döner', (
        tester,
      ) async {
        sahte
          ..hesap(rol)
          ..kullanici.koy(Rol.kurum, kurulus: 'Şehir Hastanesi');
        await sahte.ac(tester);
        for (final adres in [
          '/yonetim/kullanicilar',
          '/yonetim/kullanicilar/hesap-1',
        ]) {
          await tester.git(adres);
          expect(find.text('Şehir Hastanesi'), findsNothing);
          expect(find.widgetWithText(AppBar, 'Ana Sayfa'), findsOneWidget);
        }
      });
    }
  });

  ekranKurallari('E25 Kullanıcılar', (tester) async {
    sahte.kullanici
      ..koy(
        Rol.firma,
        kurulus:
            'Uzun Adlı Anadolu Medikal Sanayi ve Dış Ticaret Limited Şirketi',
        adSoyad: 'Abdurrahman Büyükkaramanlıoğlu Yetkilioğlu',
        eposta: 'abdurrahman.buyukkaramanlioglu@uzunadlianadolumedikal.test',
      )
      ..koy(Rol.denetci);
    for (var i = 0; i < 12; i++) {
      sahte.kullanici.koy(Rol.kurum);
    }
    await listeAc(tester);
  });

  group('E26 Kullanıcı Detayı', () {
    testWidgets('kuruluş hesabının bütün bilgileri yazar', (tester) async {
      sahte.kullanici.koy(
        Rol.kurum,
        kurulus: 'Şehir Hastanesi',
        adSoyad: 'Ayşe Yılmaz',
        eposta: 'ayse@ornek.test',
        telefon: '0312 000 00 00',
      );
      await detayAc(tester, 'hesap-1');
      for (final metin in [
        'Şehir Hastanesi',
        'Onay bekliyor',
        'Kurum',
        '1234567890',
        'İstanbul',
        'Yetkili kişi',
        'Ayşe Yılmaz',
        'ayse@ornek.test',
        '0312 000 00 00',
        '4 Ocak 2027',
      ]) {
        expect(find.text(metin), findsOneWidget, reason: metin);
      }
      expect(find.text('Askı nedeni'), findsNothing);
    });

    testWidgets('denetçide kuruluş satırları yoktur', (tester) async {
      sahte.kullanici.koy(Rol.denetci, adSoyad: 'Ömer Öz');
      await detayAc(tester, 'hesap-1');
      expect(find.text('Ad soyad'), findsOneWidget);
      expect(find.text('Eklenmedi'), findsOneWidget);
      for (final metin in ['Vergi numarası', 'Şehir', 'Yetkili kişi']) {
        expect(find.text(metin), findsNothing, reason: metin);
      }
    });

    const dugmeler = ['Onayla', 'Reddet', 'Askıya al', 'Askıdan çıkar'];
    for (final (durum, beklenen) in [
      (HesapDurumu.beklemede, {'Onayla', 'Reddet'}),
      (HesapDurumu.onayli, {'Askıya al'}),
      (HesapDurumu.askida, {'Askıdan çıkar'}),
    ]) {
      testWidgets('${durum.ad} hesapta düğmeler: ${beklenen.join(', ')}', (
        tester,
      ) async {
        sahte.kullanici.koy(Rol.kurum, durum: durum);
        await detayAc(tester, 'hesap-1');
        for (final ad in dugmeler) {
          expect(
            find.text(ad),
            beklenen.contains(ad) ? findsOneWidget : findsNothing,
            reason: ad,
          );
        }
      });
    }

    testWidgets('G20 onaydan önce kuruluş adı ve vergi numarası gösterilir', (
      tester,
    ) async {
      sahte.kullanici.koy(Rol.kurum, kurulus: 'Şehir Hastanesi');
      await listeAc(tester);
      expect(sekme('Onay bekleyen (1)'), findsOneWidget);
      await tester.bas(find.text('Şehir Hastanesi'));
      await tester.bas(dolu('Onayla'));
      final soru = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('Vergi numarası: 1234567890'),
      );
      expect(soru, findsOneWidget);
      expect(tester.widget<Text>(soru).data, contains('Şehir Hastanesi'));

      await tester.bas(find.text('Vazgeç'));
      expect(sahte.kullanici.bul('hesap-1').durum, HesapDurumu.beklemede);

      await tester.bas(dolu('Onayla'));
      await tester.bas(dolu('Onayla').last);
      expect(sahte.kullanici.bul('hesap-1').durum, HesapDurumu.onayli);
      expect(find.text('Hesap onaylandı.'), findsOneWidget);
      expect(find.text('Askıya al'), findsOneWidget);

      await tester.geri();
      expect(sekme('Onay bekleyen'), findsOneWidget);
      expect(find.text('Onay bekleyen hesap yok.'), findsOneWidget);
      await tester.bas(sekme('Onaylı'));
      expect(find.text('Şehir Hastanesi'), findsOneWidget);
    });

    for (final (durum, dugme, onay, mesaj) in [
      (HesapDurumu.beklemede, 'Reddet', 'Reddet', 'Hesap reddedildi.'),
      (HesapDurumu.onayli, 'Askıya al', 'Askıya al', 'Hesap askıya alındı.'),
    ]) {
      testWidgets('G20 $dugme 5-300 karakterlik neden ister', (tester) async {
        sahte.kullanici.koy(Rol.firma, durum: durum);
        await detayAc(tester, 'hesap-1');
        await tester.bas(cerceveli(dugme));
        final gonder = dolu(onay);

        for (final neden in ['', 'abcd', 'a' * 301]) {
          await tester.yaz('Neden', neden);
          await tester.bas(gonder);
          expect(
            find.text('Neden 5 ile 300 karakter arasında olmalı.'),
            findsOneWidget,
          );
          expect(sahte.kullanici.bul('hesap-1').durum, durum);
        }

        await tester.yaz('Neden', '  Belge eksik. ');
        await tester.bas(gonder);
        expect(sahte.kullanici.neden, 'Belge eksik.');
        expect(find.text(mesaj), findsOneWidget);
        expect(find.text('Askıda'), findsOneWidget);
        expect(find.text('Belge eksik.'), findsOneWidget);
        expect(find.text('Askıdan çıkar'), findsOneWidget);
      });
    }

    testWidgets('askıdan çıkarınca neden silinir', (tester) async {
      sahte.kullanici.koy(
        Rol.firma,
        durum: HesapDurumu.askida,
        not: 'Belge eksik.',
      );
      await detayAc(tester, 'hesap-1');
      expect(find.text('Askı nedeni'), findsOneWidget);
      await tester.bas(dolu('Askıdan çıkar'));
      expect(find.text('Hesap askıdan çıkarıldı.'), findsOneWidget);
      expect(find.text('Onaylı'), findsOneWidget);
      expect(find.text('Askı nedeni'), findsNothing);
      expect(sahte.kullanici.neden, isNull);
    });

    testWidgets('işlem sürerken düğmeler kapalıdır', (tester) async {
      sahte.kullanici.koy(Rol.denetci, durum: HesapDurumu.askida);
      final yazma = sahte.kullanici.bekleyenYazma = Completer<void>();
      await detayAc(tester, 'hesap-1');
      await tester.tap(dolu('Askıdan çıkar'));
      await tester.pump();
      expect(
        tester.widget<FilledButton>(dolu('Askıdan çıkar')).enabled,
        isFalse,
      );
      expect(
        tester.widget<OutlinedButton>(cerceveli('Yönetici yap')).enabled,
        isFalse,
      );

      yazma.complete();
      await tester.pumpAndSettle();
      expect(
        tester.widget<OutlinedButton>(cerceveli('Yönetici yap')).enabled,
        isTrue,
      );
    });

    testWidgets('işlem sürerken sayfadan çıkılsa da liste yenilenir', (
      tester,
    ) async {
      sahte.kullanici.koy(
        Rol.firma,
        kurulus: 'Işık Medikal',
        durum: HesapDurumu.askida,
      );
      final yazma = sahte.kullanici.bekleyenYazma = Completer<void>();
      await listeAc(tester);
      await tester.bas(sekme('Askıda'));
      await tester.bas(find.text('Işık Medikal'));
      await tester.tap(dolu('Askıdan çıkar'));
      await tester.pump();
      await tester.geri();
      expect(find.text('Işık Medikal'), findsOneWidget);

      yazma.complete();
      await tester.pumpAndSettle();
      expect(find.text('Işık Medikal'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('başka yönetici önce davrandıysa son durum ekrana yansır', (
      tester,
    ) async {
      const mesaj = 'Hesabın durumu zaten değişmiş, listeyi yenileyin.';
      sahte.kullanici.koy(Rol.kurum);
      await detayAc(tester, 'hesap-1');
      sahte.kullanici
        ..degistir('hesap-1', durum: HesapDurumu.onayli)
        ..yazmaHatasi = const KuralHatasi(mesaj, 'G20');

      await tester.bas(dolu('Onayla'));
      await tester.bas(dolu('Onayla').last);
      expect(find.text(mesaj), findsOneWidget);
      expect(find.text('Onaylı'), findsOneWidget);
      expect(find.text('Askıya al'), findsOneWidget);
    });

    testWidgets('neden penceresindeki sunucu hatası yazılanı silmez', (
      tester,
    ) async {
      sahte.kullanici
        ..koy(Rol.kurum)
        ..yazmaHatasi = const BaglantiHatasi();
      await detayAc(tester, 'hesap-1');
      await tester.bas(cerceveli('Reddet'));
      await tester.yaz('Neden', 'Belge eksik.');
      await tester.bas(dolu('Reddet'));
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
      expect(find.text('Belge eksik.'), findsOneWidget);
    });

    testWidgets('G21 kendi hesabında düğme yerine açıklama vardır', (
      tester,
    ) async {
      sahte.kullanici.koy(
        Rol.yonetici,
        id: 'yonetici',
        durum: HesapDurumu.onayli,
      );
      await detayAc(tester, 'yonetici');
      expect(find.text('Kendi hesabınızı değiştiremezsiniz.'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
    });

    testWidgets('olmayan hesap söylenir', (tester) async {
      await detayAc(tester, 'yok');
      expect(find.text('Bu hesap bulunamadı.'), findsOneWidget);
    });
  });

  group('E26 yönetici ataması', () {
    for (final (rol, dugme, yeni, mesaj) in [
      (Rol.denetci, 'Yönetici yap', Rol.yonetici, 'Hesap yönetici yapıldı.'),
      (
        Rol.yonetici,
        'Yöneticilikten çıkar',
        Rol.denetci,
        'Hesap denetçi yapıldı.',
      ),
    ]) {
      testWidgets('G21 ${rol.ad} hesabında "$dugme" onay ister', (
        tester,
      ) async {
        sahte.kullanici.koy(rol, durum: HesapDurumu.onayli);
        await detayAc(tester, 'hesap-1');
        await tester.bas(cerceveli(dugme));
        await tester.bas(find.text('Vazgeç'));
        expect(sahte.kullanici.bul('hesap-1').rol, rol);

        await tester.bas(cerceveli(dugme));
        await tester.bas(dolu(dugme));
        expect(sahte.kullanici.bul('hesap-1').rol, yeni);
        expect(find.text(mesaj), findsOneWidget);
        expect(find.text(yeni.ad), findsOneWidget);
      });
    }

    for (final rol in [Rol.kurum, Rol.firma]) {
      testWidgets('G21 ${rol.ad} hesabında atama düğmesi yoktur', (
        tester,
      ) async {
        sahte.kullanici.koy(rol, durum: HesapDurumu.onayli);
        await detayAc(tester, 'hesap-1');
        expect(find.text('Yöneticilik'), findsNothing);
        expect(find.textContaining('önetici yap'), findsNothing);
      });
    }
  });

  ekranKurallari('E26 Kullanıcı Detayı', (tester) async {
    sahte.kullanici.koy(
      Rol.firma,
      kurulus:
          'Uzun Adlı Anadolu Medikal Sanayi ve Dış Ticaret Limited Şirketi',
      adSoyad: 'Abdurrahman Büyükkaramanlıoğlu',
      eposta: 'abdurrahman.buyukkaramanlioglu@uzunadlianadolumedikal.test',
      durum: HesapDurumu.askida,
      not: 'Vergi levhası okunmuyor, yenisini gönderin. ' * 4,
    );
    await detayAc(tester, 'hesap-1');
  });

  ekranKurallari('E26 Kullanıcı Detayı, onay bekleyen denetçi', (tester) async {
    sahte.kullanici.koy(Rol.denetci);
    await detayAc(tester, 'hesap-1');
  });

  ekranKurallari('E26 Kullanıcı Detayı, kendi hesabı', (tester) async {
    sahte.kullanici.koy(
      Rol.yonetici,
      id: 'yonetici',
      durum: HesapDurumu.onayli,
    );
    await detayAc(tester, 'yonetici');
  });
}
