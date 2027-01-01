import 'dart:io';

import 'package:medihale_mobil/models/rol.dart';
import 'package:medihale_mobil/models/yetki.dart';

/// Beklenen değerleri dokümandaki tablolardan okur. Böylece doküman ile kod ayrılırsa test kalır.

typedef EkranSatiri = ({String no, String adres, Set<Rol> roller});

/// docs/05 "Ekran listesi". Birden çok adresi olan ekran birden çok satır verir.
List<EkranSatiri> ekranListesi() {
  final ekranlar = <EkranSatiri>[];
  for (final satir in _satirlar('docs/05-ui-ux-guidelines.md')) {
    if (!RegExp(r'^E\d\d$').hasMatch(satir.first)) continue;
    final [no, _, adresler, kim, ...] = satir;
    for (final adres in RegExp('`([^`]+)`').allMatches(adresler)) {
      ekranlar.add((no: no, adres: adres[1]!, roller: _roller(kim)));
    }
  }
  return ekranlar;
}

Set<Rol> _roller(String kim) {
  if (kim.startsWith('Herkes')) return Rol.values.toSet();
  final metin = kim.toLowerCase();
  return {
    if (metin.contains('kurum')) Rol.kurum,
    if (metin.contains('firma') || metin.contains('teklifin sahibi')) Rol.firma,
    if (metin.contains('denetçi')) Rol.denetci,
    if (metin.contains('yönetici')) Rol.yonetici,
  };
}

/// docs/06 "Yetkiler": her rolün yetki kodları.
Map<Rol, Set<String>> rolYetkileri() {
  const sutunlar = [Rol.yonetici, Rol.kurum, Rol.firma, Rol.denetci];
  final sonuc = {for (final rol in Rol.values) rol: <String>{}};
  for (final satir in _satirlar('docs/06-authentication-authorization.md')) {
    final kod = RegExp(r'^`([a-z]+\.[a-z]+)`$').firstMatch(satir.first)?[1];
    if (kod == null || satir.length != 6) continue;
    for (final (i, rol) in sutunlar.indexed) {
      if (satir[i + 2] == 'Var') sonuc[rol]!.add(kod);
    }
  }
  return sonuc;
}

/// Veritabanındaki `yetki` tablosunun başlangıç satırları.
List<YetkiTanimi> yetkiTablosu() {
  final sql = File('supabase/migrations/0006_sabit_veri.sql')
      .readAsStringSync();
  final yetkiler = sql.split('insert into public.yetki').last.split(';').first;
  return [
    for (final satir in RegExp(
      r"\('([^']+)', '([^']+)', '([^']+)'\)",
    ).allMatches(yetkiler))
      YetkiTanimi(kod: satir[1]!, ad: satir[2]!, modul: satir[3]!),
  ];
}

/// docs/modules/role-management.md "E27": her yetkinin verilebileceği roller.
Map<String, Set<Rol>> verilebilirRolTablosu() => {
  for (final satir in _satirlar('docs/modules/role-management.md'))
    if (satir.length == 2)
      for (final kod in RegExp('`([a-z]+[.][a-z]+)`').allMatches(satir.first))
        kod[1]!: satir.last == 'Hepsi'
            ? Rol.values.toSet()
            : _roller(satir.last),
};

/// docs/modules/dashboard.md "Veri": her rolün ana sayfa sayıları.
Map<Rol, Set<String>> ozetAlanlari() => {
  for (final satir in _satirlar('docs/modules/dashboard.md'))
    if (satir.length == 2)
      for (final rol in Rol.values)
        if (satir.first == rol.ad)
          rol: {
            for (final alan in RegExp('`([a-z0-9_]+)`').allMatches(satir.last))
              alan[1]!,
          },
};

/// docs/modules/dashboard.md "Ekran": her rolün ana sayfa kısayolları.
Map<Rol, List<String>> kisayollar() => {
  for (final satir in _satirlar('docs/modules/dashboard.md'))
    if (satir.length == 3)
      for (final rol in Rol.values)
        if (satir.first == rol.ad) rol: satir.last.split(', '),
};

/// docs/modules/reporting.md "Kaydedilen işlemler": işlem kodları.
Set<String> islemKodlari() => {
  for (final satir in _satirlar('docs/modules/reporting.md'))
    if (satir.length == 2)
      for (final kod in RegExp('`([a-z_]+[.][a-z_]+)`').allMatches(satir.first))
        kod[1]!,
};

/// supabase/migrations/ ile açılan tablo ve görünümler. Yenisi eklenince testlere kendiliğinden girer.
Set<String> tablolar() => {
  for (final ad in RegExp(
    r'create (?:table|view) public\.(\w+)',
  ).allMatches(_migrationlar()))
    ad[1]!,
};

/// Uygulamanın çağırabildiği fonksiyonlar ve parametrelerinin türleri.
Map<String, Map<String, String>> fonksiyonlar() => {
  for (final tanim in RegExp(
    r'create function public\.(\w+)\(([^)]*)\)',
  ).allMatches(_migrationlar()))
    tanim[1]!: {
      for (final alan in RegExp(
        r'(p_\w+) ([a-z]+(?:\[\])?)',
      ).allMatches(tanim[2]!))
        alan[1]!: alan[2]!,
    },
};

String _migrationlar() => [
  for (final dosya in Directory('supabase/migrations').listSync())
    if (dosya is File) dosya.readAsStringSync(),
].join('\n');

/// Markdown tablo satırlarının hücreleri.
Iterable<List<String>> _satirlar(String dosya) sync* {
  for (final satir in File(dosya).readAsLinesSync()) {
    if (!satir.startsWith('|')) continue;
    final hucreler = satir.split('|').map((h) => h.trim()).toList();
    yield hucreler.sublist(1, hucreler.length - 1);
  }
}

/// docs/05 "Renkler": ana renkler ve durum etiketlerinin zemin, yazı renkleri.
Map<String, List<String>> renkTablosu() => {
  for (final satir in _satirlar('docs/05-ui-ux-guidelines.md'))
    if (satir.length == 3 && satir[1].startsWith('`#'))
      satir.first: [
        for (final hucre in satir.skip(1))
          if (hucre.startsWith('`#')) hucre.replaceAll('`', ''),
      ],
};

/// docs/04 "Sabit kategoriler": kategori adı ve rengi.
Map<String, String> kategoriRenkleri() => {
  for (final satir in _satirlar('docs/04-database-design.md'))
    if (satir.length == 3 && satir[1].startsWith('`#'))
      satir.first: satir[1].replaceAll('`', ''),
};
