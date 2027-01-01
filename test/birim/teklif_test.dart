import 'package:flutter_test/flutter_test.dart';
import 'package:medihale_mobil/models/ihale_durumu.dart';
import 'package:medihale_mobil/models/teklif.dart';
import 'package:medihale_mobil/models/teklif_araligi.dart';
import 'package:medihale_mobil/models/teklif_sonucu.dart';

void main() {
  const satir = <String, dynamic>{
    'id': 'teklif-1',
    'ihale_id': 'ihale-1',
    'ihale_basligi': 'Eldiven Alımı',
    'ihale_durumu': 'acik',
    'son_tarih': '2027-01-24',
    'kurum_adi': 'Şehir Hastanesi',
    'firma_id': 'firma-1',
    'firma_adi': 'Işık Medikal',
    'urun_id': 'urun-1',
    'urun_adi': 'Steril eldiven',
    'birim_fiyat_kurus': 4850,
    'miktar': 5000,
    'birim': 'çift',
    'toplam_kurus': 24250000,
    'teslim_gunu': 10,
    'aciklama': 'Kutuda 50 çift.',
    'sonuc': 'bekliyor',
    'verildi': '2027-01-05T06:30:00+00:00',
    'guncellendi': '2027-01-06T06:30:00+00:00',
  };
  Teklif teklif([Map<String, dynamic> fark = const {}]) =>
      Teklif.fromJson({...satir, ...fark});
  GelenTeklif gelen(
    String id, {
    int kurus = 4850,
    int teslim = 10,
    String verildi = '2027-01-05T06:30:00+00:00',
    int sart = 0,
    int karsilanan = 0,
  }) => GelenTeklif(
    teklif({
      'id': id,
      'birim_fiyat_kurus': kurus,
      'teslim_gunu': teslim,
      'verildi': verildi,
    }),
    sartSayisi: sart,
    karsilanan: karsilanan,
  );

  group('Teklif.fromJson', () {
    test('bütün alanları doğru sütundan okur', () {
      final okunan = teklif();
      expect(
        (okunan.id, okunan.ihaleId, okunan.ihaleBasligi, okunan.kurumAdi),
        ('teklif-1', 'ihale-1', 'Eldiven Alımı', 'Şehir Hastanesi'),
      );
      expect(
        (okunan.firmaId, okunan.firmaAdi, okunan.urunId, okunan.urunAdi),
        ('firma-1', 'Işık Medikal', 'urun-1', 'Steril eldiven'),
      );
      expect(
        (okunan.birimFiyatKurus, okunan.miktar, okunan.birim),
        (4850, 5000, 'çift'),
      );
      expect(
        (okunan.toplamKurus, okunan.teslimGunu, okunan.aciklama),
        (24250000, 10, 'Kutuda 50 çift.'),
      );
      expect(
        (okunan.ihaleDurumu, okunan.sonuc, okunan.sonTarih),
        (IhaleDurumu.acik, TeklifSonucu.bekliyor, DateTime(2027, 1, 24)),
      );
      expect(okunan.verildi.toUtc(), DateTime.utc(2027, 1, 5, 6, 30));
      expect(okunan.guncellendi.toUtc(), DateTime.utc(2027, 1, 6, 6, 30));
      expect(okunan.verildi.isUtc, isFalse);
    });

    test('tanımadığı sonucu sessizce kabul etmez', () {
      expect(() => teklif({'sonuc': 'belirsiz'}), throwsArgumentError);
    });

    test('K3 fiyat ondalıklı gelirse kabul edilmez', () {
      expect(
        () => teklif({'birim_fiyat_kurus': 48.5}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  test('birim fiyat ve teslim süresi birimiyle yazılır', () {
    expect(teklif().birimFiyatMetni, '48,50 TL / çift');
    expect(teklif().teslimMetni, '10 gün');
  });

  test('şart yanıtı, şartın sırasını ve metnini de okur', () {
    final yanit = SartYaniti.fromJson(const {
      'karsiliyor': false,
      'aciklama': 'Stokta yok.',
      'ihale_sarti': {'id': 'sart-2', 'sira': 2, 'metin': 'Steril olmalı.'},
    });
    expect(
      (yanit.sartId, yanit.sira, yanit.sartMetni),
      ('sart-2', 2, 'Steril olmalı.'),
    );
    expect((yanit.karsiliyor, yanit.aciklama), (false, 'Stokta yok.'));
  });

  group('G23 karşılanan şartların özeti', () {
    for (final (sart, karsilanan, beklenen) in [
      (0, 0, null),
      (4, 3, "4 şarttan 3'ünü karşılıyor"),
      (4, 4, 'Bütün şartları karşılıyor'),
      (4, 0, '4 şarttan hiçbirini karşılamıyor'),
      (1, 1, 'Bütün şartları karşılıyor'),
      (1, 0, '1 şarttan hiçbirini karşılamıyor'),
    ]) {
      test('$sart şart, $karsilanan karşılanan: $beklenen', () {
        expect(
          gelen('a', sart: sart, karsilanan: karsilanan).sartOzeti,
          beklenen,
        );
      });
    }

    test('ek, 20 şarta kadar her sayıya uyar', () {
      const ekler = [
        "1'ini", "2'sini", "3'ünü", "4'ünü", "5'ini", //
        "6'sını", "7'sini", "8'ini", "9'unu", "10'unu",
        "11'ini", "12'sini", "13'ünü", "14'ünü", "15'ini",
        "16'sını", "17'sini", "18'ini", "19'unu",
      ];
      expect(
        [
          for (var sayi = 1; sayi < 20; sayi++)
            gelen('a', sart: 20, karsilanan: sayi).sartOzeti,
        ],
        [for (final ek in ekler) '20 şarttan $ek karşılıyor'],
      );
    });
  });

  group('sıralama', () {
    List<String> sirala(TeklifSirasi sira, List<GelenTeklif> teklifler) => [
      for (final gelen in sira.sirala(teklifler)) gelen.teklif.id,
    ];

    test('fiyata göre artar, eşitlikte hızlı teslim eden önce gelir', () {
      expect(
        sirala(TeklifSirasi.fiyat, [
          gelen('pahalı', kurus: 5000, teslim: 1),
          gelen('ucuz yavaş', kurus: 4000, teslim: 30),
          gelen('ucuz hızlı', kurus: 4000, teslim: 5),
        ]),
        ['ucuz hızlı', 'ucuz yavaş', 'pahalı'],
      );
    });

    test('teslim süresine göre artar, eşitlikte ucuz olan önce gelir', () {
      expect(
        sirala(TeklifSirasi.teslim, [
          gelen('yavaş', kurus: 1000, teslim: 30),
          gelen('hızlı pahalı', kurus: 5000, teslim: 5),
          gelen('hızlı ucuz', kurus: 4000, teslim: 5),
        ]),
        ['hızlı ucuz', 'hızlı pahalı', 'yavaş'],
      );
    });

    test('ikisi de eşitse önce verilen önce gelir', () {
      expect(
        sirala(TeklifSirasi.fiyat, [
          gelen('sonra', verildi: '2027-01-06T06:30:00+00:00'),
          gelen('önce', verildi: '2027-01-05T06:30:00+00:00'),
        ]),
        ['önce', 'sonra'],
      );
    });
  });

  group('G17 TeklifAraligi', () {
    final aralik = TeklifAraligi.fromJson(const {
      'alt': 4200,
      'orta': 4800,
      'ust': 5500,
      'teklif_sayisi': 7,
    });

    test('değerleri doğru sütundan okur', () {
      expect(
        (aralik.altKurus, aralik.ortaKurus, aralik.ustKurus),
        (4200, 4800, 5500),
      );
      expect(aralik.teklifSayisi, 7);
    });

    const altinda = 'Fiyatınız önerilen aralığın altında.';
    const ustunde = 'Fiyatınız önerilen aralığın üstünde.';
    for (final (kurus, beklenen) in [
      (4199, altinda),
      (4200, null),
      (4201, null),
      (5499, null),
      (5500, null),
      (5501, ustunde),
    ]) {
      test('$kurus kuruş: ${beklenen ?? 'uyarı yok'}', () {
        expect(aralik.uyari(kurus), beklenen);
      });
    }
  });

  test('G16 sonuç, seçilen teklifi ve gerekçeyi okur', () {
    final sonuc = IhaleSonucu.fromJson(const {
      'ihale_id': 'ihale-1',
      'teklif_id': 'teklif-2',
      'gerekce': 'En kısa teslim süresi.',
      'secildi': '2027-02-22T11:30:00+00:00',
    });
    expect(
      (sonuc.ihaleId, sonuc.teklifId, sonuc.gerekce),
      ('ihale-1', 'teklif-2', 'En kısa teslim süresi.'),
    );
    expect(sonuc.secildi.toUtc(), DateTime.utc(2027, 2, 22, 11, 30));
  });
}
