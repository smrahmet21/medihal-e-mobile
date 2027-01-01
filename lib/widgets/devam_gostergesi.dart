import 'package:material_ui/material_ui.dart';

import 'hata_kutusu.dart';

/// Uzun listenin sonunda durur, ekrana girince sıradaki sayfayı ister.
///
/// Her sayfadan sonra yenisi çizilsin diye anahtarı yüklenen kayıt sayısını içermelidir.
class DevamGostergesi extends StatefulWidget {
  const DevamGostergesi({
    required this.hata,
    required this.yukle,
    required ValueKey<Object> super.key,
  });

  /// Son deneme başarısızsa hatası. O zaman yalnızca düğmeye basınca yeniden denenir.
  final Object? hata;
  final VoidCallback yukle;

  @override
  State<DevamGostergesi> createState() => _DevamGostergesiState();
}

class _DevamGostergesiState extends State<DevamGostergesi> {
  @override
  void initState() {
    super.initState();
    if (widget.hata == null) {
      // Sağlayıcı ekran çizilirken değiştirilemez.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.yukle();
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.hata == null
      ? const Padding(
          padding: EdgeInsets.all(16),
          child: Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Devamı yükleniyor',
            ),
          ),
        )
      : HataKutusu(hata: widget.hata!, yenile: widget.yukle);
}
