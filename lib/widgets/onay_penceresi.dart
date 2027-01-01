import 'package:material_ui/material_ui.dart';

/// Geri alınamayan işlemlerden önce sorar. Düğmede işlemin adı yazar, "Tamam" yazmaz.
class OnayPenceresi extends StatelessWidget {
  const OnayPenceresi({
    required this.baslik,
    required this.mesaj,
    required this.onayMetni,
    this.vazgecMetni = 'Vazgeç',
    super.key,
  });

  final String baslik;
  final String mesaj;
  final String onayMetni;
  final String vazgecMetni;

  /// Pencere dışına dokunmak ve geri tuşu da vazgeçmek sayılır.
  Future<bool> sor(BuildContext context) async =>
      await showDialog<bool>(context: context, builder: (_) => this) ?? false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(baslik),
      content: Text(mesaj),
      scrollable: true,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(vazgecMetni),
        ),
        FilledButton(
          key: const ValueKey('onay'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(onayMetni),
        ),
      ],
    );
  }
}

/// Teklif formu ve Teklif Detayı aynı soruyu sorar.
const teklifGeriCekmeOnayi = OnayPenceresi(
  baslik: 'Teklif geri çekilsin mi?',
  mesaj: 'Teklifiniz silinir. İhale açık olduğu sürece yeniden teklif verebilirsiniz.',
  onayMetni: 'Geri çek',
);
