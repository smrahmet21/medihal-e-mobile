import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:medihale_mobil/core/yetkiler.dart';
import 'package:medihale_mobil/models/ihale.dart';
import 'package:medihale_mobil/models/ihale_detayi.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/oturum.dart';
import 'package:medihale_mobil/models/rol.dart';

import '../destek/dokuman.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  const satir = <String, dynamic>{
    'id': '4f1c',
    'kurum_id': 'kurum-1',
    'kurum_adi': 'Şehir Hastanesi',
    'sehir_adi': 'İstanbul',
    'kategori_id': 1,
    'kategori_adi': 'Cerrahi Malzeme',
    'kategori_rengi': '#0F6B70',
    'urun_turu_id': 11,
    'urun_adi': 'Cerrahi eldiven',
    'birim': 'çift',
    'gorsel': 'cerrahi-eldiven.jpg',
    'baslik': 'Eldiven Alımı',
    'aciklama': 'Ameliyathane için.',
    'miktar': 5000,
    'yayin_tarihi': '2027-01-04',
    'son_tarih': '2027-01-24',
    'durum': 'acik',
    'kalan_gun': 20,
    'iptal_nedeni': null,
    'takipte': true,
  };
  Ihale ihale([Map<String, dynamic> fark = const {}]) =>
      Ihale.fromJson({...satir, ...fark});

  group('Ihale.fromJson', () {
    test('bütün alanları doğru sütundan okur', () {
      final okunan = ihale();
      expect(
        (okunan.id, okunan.kurumId, okunan.kurumAdi, okunan.sehirAdi),
        ('4f1c', 'kurum-1', 'Şehir Hastanesi', 'İstanbul'),
      );
      expect(
        (okunan.kategoriId, okunan.kategoriAdi, okunan.kategoriRengi),
        (1, 'Cerrahi Malzeme', '#0F6B70'),
      );
      expect(
        (okunan.urunTuruId, okunan.urunAdi, okunan.birim, okunan.gorsel),
        (11, 'Cerrahi eldiven', 'çift', 'cerrahi-eldiven.jpg'),
      );
      expect(
        (okunan.baslik, okunan.aciklama, okunan.miktar),
        ('Eldiven Alımı', 'Ameliyathane için.', 5000),
      );
      expect(okunan.yayinTarihi, DateTime(2027, 1, 4));
      expect(okunan.sonTarih, DateTime(2027, 1, 24));
      expect(
        (okunan.durum, okunan.kalanGun, okunan.iptalNedeni, okunan.takipte),
        (IhaleDurumu.acik, 20, null, true),
      );
    });

    test('iptal nedenini okur, görsel boş olabilir', () {
      final okunan = ihale({
        'durum': 'iptal',
        'iptal_nedeni': 'Bütçe değişti.',
        'gorsel': null,
      });
      expect(okunan.iptalNedeni, 'Bütçe değişti.');
      expect(okunan.gorsel, isNull);
    });

    test('tanımadığı durumu adıyla söyler, sessizce kabul etmez', () {
      expect(
        () => ihale({'durum': 'taslak'}),
        throwsA(
          isA<ArgumentError>().having((h) => '$h', 'mesaj', contains('taslak')),
        ),
      );
    });
  });

  test('miktar binlik ayırıcı ve birimle yazılır', () {
    expect(ihale().miktarMetni, '5.000 çift');
    expect(ihale({'miktar': 1, 'birim': 'adet'}).miktarMetni, '1 adet');
  });

  group('kartta yazan süre', () {
    for (final (durum, kalan, beklenen) in [
      ('acik', 0, 'Bugün son gün'),
      ('acik', 1, 'Yarın son gün'),
      ('acik', 2, 'Son 2 gün'),
      ('acik', 20, 'Son 20 gün'),
      ('yakinda', 27, 'Yayın: 4 Ocak 2027'),
      ('kapali', -1, 'Son tarih: 24 Ocak 2027'),
      ('iptal', 5, 'Son tarih: 24 Ocak 2027'),
    ]) {
      test('$durum, $kalan gün: $beklenen', () {
        expect(
          ihale({'durum': durum, 'kalan_gun': kalan}).zamanMetni,
          beklenen,
        );
      });
    }
  });

  test('sıralama: önce süren ihaleler, sonra en son bitenler', () {
    Ihale olan(String id, String durum, String son) =>
        ihale({'id': id, 'durum': durum, 'son_tarih': son});
    final sirali = [
      olan('eski', 'kapali', '2026-11-01'),
      olan('uzak', 'acik', '2027-03-01'),
      olan('yeni biten', 'iptal', '2026-12-30'),
      olan('b aynı gün', 'yakinda', '2027-01-10'),
      olan('a aynı gün', 'acik', '2027-01-10'),
    ].sirala();
    expect(
      [for (final i in sirali) i.id],
      ['a aynı gün', 'b aynı gün', 'uzak', 'yeni biten', 'eski'],
    );
  });

  test('aynı değerli süzgeçler eşittir, biri değişirse değildir', () {
    const IhaleSuzgeci ayni = (
      kelime: '',
      durum: IhaleDurumu.acik,
      kategoriId: null,
      sehirId: null,
    );
    expect(ayni, varsayilanSuzgec);
    expect((
      kelime: '',
      durum: null,
      kategoriId: null,
      sehirId: null,
    ), isNot(varsayilanSuzgec));
  });

  // docs/modules/tender.md "E06 İhale Detayı" tablosu. Her satır ayrı testtir.
  group('ihaleDugmeleri', () {
    final yetkiler = rolYetkileri();

    Set<IhaleDugmesi> dugmeler(
      Rol rol,
      IhaleDurumu durum, {
      bool uygunUrunVar = false,
      bool teklifiVar = false,
      bool sonucSecildi = false,
      bool teklifVerildi = true,
      String? kurulusId,
      Set<String> kapatilan = const {},
    }) => ihaleDugmeleri(
      oturum: OturumAcik(
        rol,
        yetkiler[rol]!.difference(kapatilan),
        kurulusId:
            kurulusId ??
            switch (rol) {
              Rol.kurum => 'kurum-1',
              Rol.firma => 'firma-1',
              _ => null,
            },
      ),
      ihale: ihale({'durum': durum.name}),
      uygunUrunVar: uygunUrunVar,
      teklifiVar: teklifiVar,
      sonucSecildi: sonucSecildi,
      teklifVerildi: teklifVerildi,
    );

    test('firma, kategoride ürünü var, açık: teklif ver ve takip', () {
      expect(dugmeler(Rol.firma, IhaleDurumu.acik, uygunUrunVar: true), {
        IhaleDugmesi.teklifVer,
        IhaleDugmesi.takip,
      });
    });

    test('firma, teklifi var, açık: teklifimi düzenle ve takip', () {
      expect(
        dugmeler(
          Rol.firma,
          IhaleDurumu.acik,
          uygunUrunVar: true,
          teklifiVar: true,
        ),
        {IhaleDugmesi.teklifiDuzenle, IhaleDugmesi.takip},
      );
    });

    test('G10 firma, kategoride ürünü yok, açık: ürün ekle', () {
      expect(dugmeler(Rol.firma, IhaleDurumu.acik), {IhaleDugmesi.urunEkle});
    });

    test('firma, kapalı, yakında veya iptal: düğme yok', () {
      for (final durum in IhaleDurumu.values) {
        if (durum == IhaleDurumu.acik) continue;
        expect(
          dugmeler(Rol.firma, durum, uygunUrunVar: true, teklifiVar: true),
          isEmpty,
          reason: durum.ad,
        );
      }
    });

    test('G18 ihalenin kurumu, yakında: düzenle ve sil', () {
      expect(dugmeler(Rol.kurum, IhaleDurumu.yakinda), {
        IhaleDugmesi.duzenle,
        IhaleDugmesi.sil,
      });
    });

    test('G19 ihalenin kurumu, açık: yalnızca iptal', () {
      expect(dugmeler(Rol.kurum, IhaleDurumu.acik), {IhaleDugmesi.iptalEt});
    });

    test('ihalenin kurumu, kapalı: teklifler ve kazanan seçimi', () {
      expect(dugmeler(Rol.kurum, IhaleDurumu.kapali), {
        IhaleDugmesi.teklifleriGor,
        IhaleDugmesi.kazananSec,
      });
    });

    test('G16 kazanan seçildiyse yalnızca teklifler', () {
      expect(dugmeler(Rol.kurum, IhaleDurumu.kapali, sonucSecildi: true), {
        IhaleDugmesi.teklifleriGor,
      });
    });

    test('G16 teklif verilmediyse kazanan seçimi yok', () {
      expect(dugmeler(Rol.kurum, IhaleDurumu.kapali, teklifVerildi: false), {
        IhaleDugmesi.teklifleriGor,
      });
    });

    test('G19 ihalenin kurumu, iptal: düğme yok', () {
      expect(dugmeler(Rol.kurum, IhaleDurumu.iptal), isEmpty);
    });

    test('denetçi: yalnızca kapalı ihalede teklifler', () {
      for (final durum in IhaleDurumu.values) {
        expect(
          dugmeler(Rol.denetci, durum),
          durum == IhaleDurumu.kapali ? {IhaleDugmesi.teklifleriGor} : isEmpty,
          reason: durum.ad,
        );
      }
    });

    test('G25 yönetici ve başka kurum: hiçbir durumda düğme yok', () {
      for (final durum in IhaleDurumu.values) {
        expect(dugmeler(Rol.yonetici, durum), isEmpty, reason: durum.ad);
        expect(
          dugmeler(Rol.kurum, durum, kurulusId: 'kurum-2'),
          isEmpty,
          reason: durum.ad,
        );
      }
    });

    test('G22 kapatılan yetkinin düğmesi görünmez', () {
      for (final (rol, durum, yetki, beklenen) in [
        (Rol.firma, IhaleDurumu.acik, Yetki.teklifVer, {IhaleDugmesi.takip}),
        (Rol.firma, IhaleDurumu.acik, Yetki.takipYaz, {IhaleDugmesi.teklifVer}),
        (Rol.kurum, IhaleDurumu.acik, Yetki.ihaleYaz, <IhaleDugmesi>{}),
        (Rol.kurum, IhaleDurumu.yakinda, Yetki.ihaleYaz, <IhaleDugmesi>{}),
        (Rol.kurum, IhaleDurumu.kapali, Yetki.teklifIncele, <IhaleDugmesi>{}),
        (
          Rol.kurum,
          IhaleDurumu.kapali,
          Yetki.kazananSec,
          {IhaleDugmesi.teklifleriGor},
        ),
        (Rol.denetci, IhaleDurumu.kapali, Yetki.teklifIncele, <IhaleDugmesi>{}),
      ]) {
        expect(
          dugmeler(rol, durum, uygunUrunVar: true, kapatilan: {yetki}),
          beklenen,
          reason: '${rol.ad} ${durum.ad} $yetki',
        );
      }
      expect(
        dugmeler(Rol.firma, IhaleDurumu.acik, kapatilan: {Yetki.urunYaz}),
        isEmpty,
      );
    });
  });
}
