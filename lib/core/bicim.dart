import 'package:intl/intl.dart';

import 'hatalar.dart';

/// Ekranda gösterilen ve ekrandan okunan değerlerin tek çeviri yeri.
/// Para kuruş cinsinden tam sayıdır (K3).
const _dil = 'tr_TR';

final _tutar = RegExp(r'^(\d+)(?:[.,](\d{1,2}))?$');

/// `48,50`, `48.5` ve `48` kabul edilir, kuruş döner (G12).
/// Binlik ayırıcı kabul edilmez: `1.250` bin iki yüz elli mi, 1,25 mi belli değildir.
int paraOku(String metin) {
  final eslesme = _tutar.firstMatch(metin.trim());
  // Ondalık kısım iki haneye tamamlanınca iki parçanın yan yana yazılışı kuruşun kendisidir.
  final kurus = eslesme == null
      ? null
      : int.tryParse('${eslesme[1]}${(eslesme[2] ?? '').padRight(2, '0')}');
  if (kurus == null) {
    throw const KuralHatasi(
      'Tutarı 48,50 biçiminde yazın, binlik ayırıcı kullanmayın.',
      'G12',
    );
  }
  return kurus;
}

/// `22500000` için `225.000,00 TL`.
String paraYaz(int kurus) => '${sayiYaz(kurus ~/ 100)},${_ondalik(kurus)} TL';

/// Form alanına yazılan tutar: `125000` için `1250,00`. [paraOku] bunu geri okur.
String tutarYaz(int kurus) => '${kurus ~/ 100},${_ondalik(kurus)}';

String _ondalik(int kurus) => (kurus % 100).toString().padLeft(2, '0');

/// `5000` için `5.000`.
String sayiYaz(int sayi) => NumberFormat.decimalPattern(_dil).format(sayi);

/// `4 Ocak 2027`.
String tarihYaz(DateTime tarih) => DateFormat('d MMMM y', _dil).format(tarih);

/// `4 Ocak 2027 14:30`.
String zamanYaz(DateTime zaman) =>
    DateFormat('d MMMM y HH:mm', _dil).format(zaman);

/// `14:30`.
String saatYaz(DateTime zaman) => DateFormat('HH:mm', _dil).format(zaman);

/// `Oca 2027`.
String ayYaz(DateTime ay) => DateFormat('MMM y', _dil).format(ay);

/// `2,5`.
String ondalikYaz(double sayi) => NumberFormat('0.0', _dil).format(sayi);

/// Veritabanına gönderilen gün: `2027-01-31`.
String gunKodu(DateTime gun) => gun.toIso8601String().substring(0, 10);

/// Aramada kullanılır. Veritabanındaki `ozel.kucult` ile aynı sonucu verir (G7).
/// Dart'ın küçültmesi `İ` harfini iki karaktere böler, `I` harfini de `i` yapar.
String turkceKucult(String metin) =>
    metin.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

/// Türk alfabesine göre sıralar. Veritabanı `ı` ile `i` harfini, Dart ise Ç, İ ve Ş harflerini yanlış yere koyar.
int turkceKarsilastir(String a, String b) {
  const alfabe = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';
  final ilk = turkceKucult(a);
  final ikinci = turkceKucult(b);
  for (var i = 0; i < ilk.length && i < ikinci.length; i++) {
    final fark = alfabe.indexOf(ilk[i]) - alfabe.indexOf(ikinci[i]);
    if (fark != 0) return fark;
  }
  return ilk.length - ikinci.length;
}
