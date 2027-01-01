@Tags(['backend'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/teklif_araligi.dart';
import 'package:medihale_mobil/repositories/teklif_repository.dart';

import 'ortak.dart';

typedef _Tur = ({int id, int kategoriId, String ad});

const _firmalar = [Hesap.firma1, Hesap.firma2, Hesap.firma3];

/// docs/modules/price-range.md örneği, TL olarak. Aralığı elle hesaplanmıştır: 7 fiyatta
/// %25 ikinci (42), %50 dördüncü (48), %75 altıncı (55) sıradadır.
const _ornek = [40, 42, 45, 48, 50, 55, 60];
const _ornekAraligi = (4200, 4800, 5500, 7);

/// Teklif aralığı (G17). Örnek veri sonucu etkilemesin diye her test kendi ürün türünü açar.
void main() {
  ortamiHazirla();
  final urunler = <Hesap, String>{};
  final firmaIdleri = <Hesap, String>{};
  late String kurumId;

  setUpAll(() async {
    kurumId = await kurulusId(Hesap.kurum1, 'kurum');
    for (final firma in _firmalar) {
      firmaIdleri[firma] = await kurulusId(firma, 'firma');
      urunler[firma] = await urunId(firma, 'Cerrahi Malzeme');
    }
  });

  var sayac = 0;
  String benzersiz() => '${DateTime.now().microsecondsSinceEpoch}${sayac++}';

  Future<_Tur> turAc() async {
    final ad = 'Deneme türü ${benzersiz()}';
    final cerrahi = await urunTuru('Cerrahi eldiven');
    final satir = await servis
        .from('urun_turu')
        .insert({'kategori_id': cerrahi.kategoriId, 'ad': ad, 'birim': 'adet'})
        .select('id')
        .single();
    addTearDown(() async {
      await servis.from('urun_turu').delete().eq('id', satir['id'] as int);
      await servis.from('islem_kaydi').delete().like('aciklama', '%$ad%');
    });
    return (id: satir['id'] as int, kategoriId: cerrahi.kategoriId, ad: ad);
  }

  /// Geçmiş ihale ancak doğrudan yazılabilir, uygulama geçmiş tarihli ihale açtırmaz (G18).
  Future<DenemeIhalesi> ihaleYaz(
    _Tur tur, {
    required DateTime son,
    Map<Hesap, int> teklifler = const {},
    bool iptal = false,
  }) async {
    final baslik = 'Deneme İhalesi ${benzersiz()}';
    String tarih(DateTime gun) => gun.toIso8601String().substring(0, 10);
    final satir = await servis
        .from('ihale')
        .insert({
          'kurum_id': kurumId,
          'kategori_id': tur.kategoriId,
          'urun_turu_id': tur.id,
          'baslik': baslik,
          'aciklama': 'Backend testi için açılmış ihale.',
          'miktar': 100,
          'yayin_tarihi': tarih(son.subtract(const Duration(days: 5))),
          'son_tarih': tarih(son),
          if (iptal) ...{
            'iptal_tarihi': DateTime.now().toUtc().toIso8601String(),
            'iptal_nedeni': 'Deneme için iptal edildi.',
          },
        })
        .select('id')
        .single();
    final id = satir['id'] as String;
    addTearDown(() => ihaleTemizle(id, baslik));
    if (teklifler.isNotEmpty) {
      await servis.from('teklif').insert([
        for (final MapEntry(key: firma, value: tl) in teklifler.entries)
          {
            'ihale_id': id,
            'firma_id': firmaIdleri[firma],
            'urun_id': urunler[firma],
            'birim_fiyat_kurus': tl * 100,
            'teslim_gunu': 10,
          },
      ]);
    }
    return (id: id, baslik: baslik);
  }

  DateTime gunFarki(int fark) => DateTime.parse('${gun(fark)}T00:00:00Z');

  /// Fiyatları dün kapanmış ihalelere, firmalara sırayla dağıtarak yazar.
  Future<void> gecmis(
    _Tur tur,
    List<int> fiyatlar, {
    List<Hesap> firmalar = _firmalar,
  }) async {
    for (var i = 0; i < fiyatlar.length; i += firmalar.length) {
      await ihaleYaz(
        tur,
        son: gunFarki(-1),
        teklifler: {
          for (final (sira, tl)
              in fiyatlar.skip(i).take(firmalar.length).indexed)
            firmalar[sira]: tl,
        },
      );
    }
  }

  Future<TeklifAraligi?> aralik(
    DenemeIhalesi ihale, [
    Hesap hesap = Hesap.firma1,
  ]) async => TeklifRepository(await giris(hesap)).aralik(ihale.id);

  (int, int, int, int)? degerler(TeklifAraligi? a) =>
      a == null ? null : (a.altKurus, a.ortaKurus, a.ustKurus, a.teklifSayisi);

  Future<DenemeIhalesi> acikIhale(_Tur tur) => ihaleYaz(tur, son: gunFarki(4));

  for (final (ad, fiyatlar, beklenen) in [
    ('7 fiyatlık örnek', _ornek, _ornekAraligi),
    (
      'uç fiyat üst sınırı değiştirmez',
      [40, 42, 45, 48, 50, 55, 6000],
      _ornekAraligi,
    ),
    ('sıra fark etmez', [60, 40, 50, 42, 55, 45, 48], _ornekAraligi),
    // 5 fiyatta %25 ikinci, %50 üçüncü, %75 dördüncü sıradadır.
    ('3 firmadan 5 teklif yeter', [40, 42, 45, 48, 50], (4200, 4500, 4800, 5)),
    ('4 teklif yetmez', [40, 42, 45, 48], null),
    ('hiç teklif yoksa boştur', <int>[], null),
  ]) {
    test('G17 $ad', () async {
      final tur = await turAc();
      await gecmis(tur, fiyatlar);
      expect(degerler(await aralik(await acikIhale(tur))), beklenen);
    });
  }

  test('G17 2 firmadan 5 teklif yetmez', () async {
    final tur = await turAc();
    await gecmis(
      tur,
      [40, 42, 45, 48, 50],
      firmalar: const [Hesap.firma1, Hesap.firma2],
    );
    expect(await aralik(await acikIhale(tur)), isNull);
  });

  group('G17 hangi ihaleler hesaba girer', () {
    // Hesaba giren 1 TL'lik teklif sekiz fiyatın %25'ini 42'den 40'a indirir.
    const girince = (4000, 4500, 5000, 8);

    Future<void> dene(
      Future<void> Function(_Tur tur) ekle,
      (int, int, int, int) beklenen,
    ) async {
      final tur = await turAc();
      await gecmis(tur, _ornek);
      await ekle(tur);
      expect(degerler(await aralik(await acikIhale(tur))), beklenen);
    }

    test(
      'dün kapanan girer',
      () => dene(
        (tur) => ihaleYaz(tur, son: gunFarki(-1), teklifler: {Hesap.firma1: 1}),
        girince,
      ),
    );

    test(
      'bugün biten hâlâ açıktır, girmez',
      () => dene(
        (tur) => ihaleYaz(tur, son: gunFarki(0), teklifler: {Hesap.firma1: 1}),
        _ornekAraligi,
      ),
    );

    test('tam 12 ay önce kapanan girer, bir gün eskisi girmez', () async {
      final bugun = gunFarki(0);
      final sinir = DateTime.utc(bugun.year - 1, bugun.month, bugun.day);
      await dene(
        (tur) => ihaleYaz(tur, son: sinir, teklifler: {Hesap.firma1: 1}),
        girince,
      );
      await dene(
        (tur) => ihaleYaz(
          tur,
          son: sinir.subtract(const Duration(days: 1)),
          teklifler: {Hesap.firma1: 1},
        ),
        _ornekAraligi,
      );
    });

    test(
      'iptal edilen girmez',
      () => dene(
        (tur) => ihaleYaz(
          tur,
          son: gunFarki(-1),
          teklifler: {Hesap.firma1: 1},
          iptal: true,
        ),
        _ornekAraligi,
      ),
    );

    test(
      'aynı kategorideki başka ürün girmez',
      () => dene((_) async {
        await ihaleYaz(
          await turAc(),
          son: gunFarki(-1),
          teklifler: {Hesap.firma1: 1},
        );
      }, _ornekAraligi),
    );
  });

  test('G14 açık ihaleye verilen teklif aralıktan anlaşılmaz', () async {
    final tur = await turAc();
    await gecmis(tur, _ornek);
    final ihale = await acikIhale(tur);
    final once = degerler(await aralik(ihale, Hesap.firma2));
    await teklifVer(Hesap.firma1, ihale, 100);
    expect(degerler(await aralik(ihale, Hesap.firma2)), once);
  });

  test('G17 kategoride ürünü olmayan firmaya sonuç dönmez', () async {
    final tur = await turAc();
    await gecmis(tur, _ornek);
    final ihale = await acikIhale(tur);
    final firma = await hesapAc('firma', durum: 'onayli');
    expect(await TeklifRepository(firma.istemci).aralik(ihale.id), isNull);
  });

  test('G17 kurum, denetçi, yönetici ve onaysız firma göremez', () async {
    final tur = await turAc();
    await gecmis(tur, _ornek);
    final ihale = await acikIhale(tur);
    for (final hesap in [
      Hesap.kurum1,
      Hesap.kurum2,
      Hesap.denetci,
      Hesap.yonetici,
    ]) {
      await expectLater(
        aralik(ihale, hesap),
        throwsA(yetkiHatasi),
        reason: hesap.name,
      );
    }
    final onaysiz = await hesapAc('firma');
    await expectLater(
      TeklifRepository(onaysiz.istemci).aralik(ihale.id),
      throwsA(yetkiHatasi),
    );
  });

  test('G14 yanıtta firma, kurum ve ihale bilgisi yoktur', () async {
    final tur = await turAc();
    await gecmis(tur, _ornek);
    final ihale = await acikIhale(tur);
    final satirlar = await (await giris(Hesap.firma1))
        .rpc<List<dynamic>>('teklif_araligi', params: {'p_ihale_id': ihale.id});
    expect((satirlar.single as Map<String, dynamic>).keys, {
      'alt',
      'orta',
      'ust',
      'teklif_sayisi',
    });
  });
}
