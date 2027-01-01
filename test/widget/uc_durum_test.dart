import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medihale_mobil/core/hatalar.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/widgets/bilgi_satiri.dart';
import 'package:medihale_mobil/widgets/bos_durum.dart';
import 'package:medihale_mobil/widgets/etiketler.dart';
import 'package:medihale_mobil/widgets/uc_durum.dart';

import '../destek/ekran.dart';

void main() {
  var denemeSayisi = 0;
  setUp(() => denemeSayisi = 0);

  Widget ekran(AsyncValue<List<String>> durum) => temali(
    Scaffold(
      body: UcDurum<List<String>>(
        durum: durum,
        yenile: () => denemeSayisi++,
        bosMu: (liste) => liste.isEmpty,
        bosDurum: BosDurum(
          mesaj: 'Henüz ürün eklemediniz. Teklif vermek için en az bir ürün ekleyin.',
          dugme: FilledButton(onPressed: () {}, child: const Text('Ürün ekle')),
        ),
        icerik: (liste) =>
            ListView(children: [for (final ad in liste) Text(ad)]),
      ),
    ),
  );

  final gosterge = find.byType(CircularProgressIndicator);

  testWidgets('yükleniyor durumunda gösterge görünür', (tester) async {
    await tester.pumpWidget(ekran(const AsyncLoading()));
    expect(gosterge, findsOneWidget);
  });

  testWidgets('dolu durumda içerik görünür', (tester) async {
    await tester.pumpWidget(ekran(const AsyncData(['Steril eldiven'])));
    expect(find.text('Steril eldiven'), findsOneWidget);
    expect(gosterge, findsNothing);
  });

  testWidgets('boş durumda nedeni ve düğmesi görünür', (tester) async {
    await tester.pumpWidget(ekran(const AsyncData([])));
    expect(find.textContaining('Henüz ürün eklemediniz'), findsOneWidget);
    expect(find.text('Ürün ekle'), findsOneWidget);
  });

  for (final hata in const [BaglantiHatasi(), BeklenmeyenHata()]) {
    testWidgets('${hata.runtimeType}: Yeniden dene düğmesi çalışır', (
      tester,
    ) async {
      await tester.pumpWidget(ekran(AsyncError(hata, StackTrace.empty)));
      expect(find.text(hata.mesaj), findsOneWidget);
      await tester.tap(find.text('Yeniden dene'));
      expect(denemeSayisi, 1);
    });
  }

  for (final hata in const [YetkiHatasi(), KuralHatasi('Kural bozuldu.')]) {
    testWidgets('${hata.runtimeType}: Yeniden dene düğmesi yoktur', (
      tester,
    ) async {
      await tester.pumpWidget(ekran(AsyncError(hata, StackTrace.empty)));
      expect(find.text(hata.mesaj), findsOneWidget);
      expect(find.text('Yeniden dene'), findsNothing);
    });
  }

  testWidgets('tanınmayan hatanın ayrıntısı gösterilmez', (tester) async {
    await tester.pumpWidget(
      ekran(AsyncError(StateError('secret detail'), StackTrace.empty)),
    );
    expect(find.textContaining('secret'), findsNothing);
    expect(find.text('Bir sorun oluştu, yeniden deneyin.'), findsOneWidget);
  });

  group('gerçek sağlayıcıyla', () {
    Future<WidgetRef> kur(
      WidgetTester tester,
      FutureProvider<List<String>> saglayici,
    ) async {
      late WidgetRef sonRef;
      await tester.pumpWidget(
        ProviderScope(
          retry: (sayi, hata) => null,
          child: Consumer(
            builder: (context, ref, _) {
              sonRef = ref;
              return ekran(ref.watch(saglayici));
            },
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      return sonRef;
    }

    Future<List<String>> gecikmeli(String ad) =>
        Future.delayed(const Duration(seconds: 1), () => [ad]);

    testWidgets('yenilenirken eski liste ekranda kalır', (tester) async {
      var sayi = 0;
      final liste = FutureProvider((ref) => gecikmeli('liste ${++sayi}'));
      final ref = await kur(tester, liste);
      expect(find.text('liste 1'), findsOneWidget);

      ref.invalidate(liste);
      await tester.pump();
      expect(find.text('liste 1'), findsOneWidget);
      expect(gosterge, findsNothing);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('liste 2'), findsOneWidget);
    });

    testWidgets('kullanıcı değişince öncekinin listesi gösterilmez', (
      tester,
    ) async {
      final kullanici = NotifierProvider<_Kullanici, String>(_Kullanici.new);
      final liste = FutureProvider(
        (ref) => gecikmeli('${ref.watch(kullanici)} listesi'),
      );
      final ref = await kur(tester, liste);
      expect(find.text('firma1 listesi'), findsOneWidget);

      ref.read(kullanici.notifier).degistir('firma2');
      await tester.pump();
      expect(find.text('firma1 listesi'), findsNothing);
      expect(gosterge, findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('firma2 listesi'), findsOneWidget);
    });

    testWidgets('hatadan sonra yeniden denenirken gösterge görünür', (
      tester,
    ) async {
      var sayi = 0;
      final liste = FutureProvider<List<String>>((ref) async {
        final ilk = ++sayi == 1;
        await Future<void>.delayed(const Duration(seconds: 1));
        return ilk ? throw const BaglantiHatasi() : ['geldi'];
      });
      final ref = await kur(tester, liste);
      expect(find.text('Yeniden dene'), findsOneWidget);

      ref.invalidate(liste);
      await tester.pump();
      expect(gosterge, findsOneWidget);
      expect(find.text('Yeniden dene'), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('geldi'), findsOneWidget);
    });

    testWidgets('başka sağlayıcıdan gelen hata asıl türüyle gösterilir', (
      tester,
    ) async {
      final ilk = FutureProvider<List<String>>(
        (ref) async => throw const BaglantiHatasi(),
      );
      final ikinci = FutureProvider((ref) => ref.watch(ilk.future));
      await kur(tester, ikinci);
      await tester.pump();
      expect(find.text(const BaglantiHatasi().mesaj), findsOneWidget);
    });
  });

  final durumlar = <String, AsyncValue<List<String>>>{
    'yükleniyor': const AsyncLoading(),
    'dolu': AsyncData(['Uzun ürün adı ' * 12]),
    'boş': const AsyncData([]),
    'hata': const AsyncError(BaglantiHatasi(), StackTrace.empty),
  };
  durumlar.forEach((ad, durum) {
    ekranKurallari('UcDurum, $ad', (tester) async {
      await tester.pumpWidget(ekran(durum));
    });
  });

  ekranKurallari('etiketler ve bilgi satırı', (tester) async {
    await tester.pumpWidget(
      temali(
        Scaffold(
          body: ListView(
            children: [
              Wrap(
                children: [
                  for (final durum in IhaleDurumu.values) DurumEtiketi(durum),
                  KategoriEtiketi(
                    ad: 'Uzun kategori adı ' * 4,
                    renk: '#0F6B70',
                  ),
                ],
              ),
              BilgiSatiri(
                etiket: 'Vergi numarası',
                deger: 'Uzun bir değer ' * 10,
              ),
            ],
          ),
        ),
      ),
    );
  });
}

class _Kullanici extends Notifier<String> {
  @override
  String build() => 'firma1';

  void degistir(String yeni) => state = yeni;
}
