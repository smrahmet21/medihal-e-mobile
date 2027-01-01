import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/bildirim.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/islem_kaydi.dart';
import 'package:medihale_mobil/models/rapor.dart';

import '../destek/dokuman.dart';

void main() {
  group('rapor döneminin başlangıcı', () {
    for (final (donem, bugun, beklenen) in [
      (RaporDonemi.son30Gun, DateTime(2027, 1, 15), DateTime(2026, 12, 16)),
      (RaporDonemi.son30Gun, DateTime(2028, 3), DateTime(2028, 1, 31)),
      (RaporDonemi.son6Ay, DateTime(2027, 1, 15), DateTime(2026, 7, 15)),
      (RaporDonemi.son12Ay, DateTime(2027, 1, 15), DateTime(2026, 1, 15)),
      // Ayın son günü: başlangıç bir sonraki aya taşmaz.
      (RaporDonemi.son6Ay, DateTime(2027, 8, 31), DateTime(2027, 2, 28)),
      (RaporDonemi.son6Ay, DateTime(2028, 8, 31), DateTime(2028, 2, 29)),
      (RaporDonemi.son12Ay, DateTime(2028, 2, 29), DateTime(2027, 2, 28)),
      (RaporDonemi.son6Ay, DateTime(2026, 12, 31), DateTime(2026, 6, 30)),
    ]) {
      test('${donem.ad}, $bugun', () {
        expect(donem.baslangic(bugun), beklenen);
      });
    }
  });

  group('RaporOzeti', () {
    const yanit = <String, dynamic>{
      'toplam_ihale': 9,
      'duruma_gore': {'yakinda': 0, 'acik': 2, 'kapali': 6, 'iptal': 1},
      'kategoriye_gore': [
        {'ad': 'Cerrahi Malzeme', 'renk': '#0F6B70', 'sayi': 7},
        {'ad': 'Laboratuvar', 'renk': '#7A4B9E', 'sayi': 2},
      ],
      'aya_gore': [
        {'ay': '2026-12', 'sayi': 0},
        {'ay': '2027-01', 'sayi': 9},
      ],
      'kapanan_ihale': 6,
      'sonuclanan_ihale': 4,
      'ortalama_teklif_sayisi': 2.5,
    };
    RaporOzeti ozet([Map<String, dynamic> fark = const {}]) =>
        RaporOzeti.fromJson({...yanit, ...fark});

    test('bütün alanları doğru sütundan okur', () {
      final RaporOzeti(
        :toplamIhale,
        :durumaGore,
        :kategoriyeGore,
        :ayaGore,
        :kapananIhale,
        :sonuclananIhale,
        :ortalamaTeklifSayisi,
      ) = ozet();
      expect(toplamIhale, 9);
      expect(durumaGore, {
        IhaleDurumu.yakinda: 0,
        IhaleDurumu.acik: 2,
        IhaleDurumu.kapali: 6,
        IhaleDurumu.iptal: 1,
      });
      expect(kategoriyeGore, [
        (ad: 'Cerrahi Malzeme', renk: '#0F6B70', sayi: 7),
        (ad: 'Laboratuvar', renk: '#7A4B9E', sayi: 2),
      ]);
      expect(ayaGore, [
        (ay: DateTime(2026, 12), sayi: 0),
        (ay: DateTime(2027), sayi: 9),
      ]);
      expect((kapananIhale, sonuclananIhale), (6, 4));
      expect(ortalamaTeklifSayisi, 2.5);
    });

    test('ortalama tam sayı veya boş gelebilir', () {
      expect(ozet({'ortalama_teklif_sayisi': 3}).ortalamaTeklifSayisi, 3.0);
      expect(ozet({'ortalama_teklif_sayisi': null}).ortalamaTeklifSayisi, null);
    });

    test('sonuçlanma yüzdesi yuvarlanır, kapanan ihale yoksa hesaplanmaz', () {
      for (final (kapanan, sonuclanan, beklenen) in [
        (6, 4, 67),
        (3, 1, 33),
        (4, 4, 100),
        (5, 0, 0),
        (0, 0, null),
      ]) {
        final rapor = ozet({
          'kapanan_ihale': kapanan,
          'sonuclanan_ihale': sonuclanan,
        });
        expect(
          rapor.sonuclanmaYuzdesi,
          beklenen,
          reason: '$kapanan kapanan, $sonuclanan sonuçlanan',
        );
      }
    });
  });

  group('işlem kaydı', () {
    const satir = {
      'id': 'k1',
      'yapan_adi': 'Ayşe Yılmaz',
      'islem': 'ihale.iptal',
      'ihale_id': '4f1c',
      'aciklama': 'Eldiven Alımı ihalesini iptal etti.',
      'zaman': '2027-01-04T11:30:00+00:00',
    };

    test('bütün alanları doğru sütundan okur', () {
      final kayit = IslemKaydi.fromJson(satir);
      expect(kayit.id, 'k1');
      expect(kayit.yapanAdi, 'Ayşe Yılmaz');
      expect(kayit.islem, 'ihale.iptal');
      expect(kayit.islemAdi, 'İhale iptal edildi');
      expect(kayit.ihaleId, '4f1c');
      expect(kayit.aciklama, 'Eldiven Alımı ihalesini iptal etti.');
      expect(kayit.zaman.toUtc(), DateTime.utc(2027, 1, 4, 11, 30));
    });

    test('silinen ihalenin kaydında kimlik, yeni işlemin adı yoktur', () {
      final kayit = IslemKaydi.fromJson({
        ...satir,
        'ihale_id': null,
        'islem': 'arsiv.ekle',
      });
      expect(kayit.ihaleId, isNull);
      expect(kayit.islemAdi, 'arsiv.ekle');
    });

    test('her işlem kodunun Türkçe adı vardır', () {
      expect(islemKodlari(), hasLength(18));
      expect(islemAdlari.keys.toSet(), islemKodlari());
      expect(
        islemAdlari.values.toSet(),
        hasLength(18),
        reason: 'ad yinelenmez',
      );
    });

    test('kayıtlar güne göre toplanır, sıra değişmez', () {
      IslemKaydi kayit(String id, DateTime zaman) => IslemKaydi(
        id: id,
        yapanAdi: 'Ayşe Yılmaz',
        islem: 'ihale.ekle',
        ihaleId: null,
        aciklama: '',
        zaman: zaman,
      );
      final gunler = guneGore([
        kayit('1', DateTime(2027, 1, 5)),
        kayit('2', DateTime(2027, 1, 4, 23, 59)),
        kayit('3', DateTime(2027, 1, 4)),
        kayit('4', DateTime(2026, 1, 4)),
      ]);
      expect(
        [
          for (final (:gun, :kayitlar) in gunler)
            (gun, [for (final kayit in kayitlar) kayit.id].join()),
        ],
        [
          (DateTime(2027, 1, 5), '1'),
          (DateTime(2027, 1, 4), '23'),
          (DateTime(2026, 1, 4), '4'),
        ],
      );
      expect(guneGore(const []), isEmpty);
    });
  });

  test('bildirim türleri docs/modules/notification.md ile aynıdır', () {
    final kodlar = {
      for (final satir in File(
        'docs/modules/notification.md',
      ).readAsLinesSync())
        ?RegExp(r'^\| `([a-z_]+)` \|').firstMatch(satir)?[1],
    };
    expect(kodlar, hasLength(5));
    expect({
      for (final tur in BildirimTuru.values)
        if (tur != BildirimTuru.diger) tur.kod,
    }, kodlar);
  });
}
