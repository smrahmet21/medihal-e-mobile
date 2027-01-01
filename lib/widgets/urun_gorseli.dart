import 'package:material_ui/material_ui.dart';

import '../core/tema.dart';

/// Ürün türünün fotoğrafı. Görseli olmayan ürün, kategorisinin renginde bir zemin ve simgeyle gösterilir.
class UrunGorseli extends StatelessWidget {
  const UrunGorseli({
    required this.gorsel,
    required this.renk,
    this.genislik = double.infinity,
    required this.yukseklik,
    super.key,
  });

  /// `assets/gorsel/` içindeki dosya adı.
  final String? gorsel;

  /// Kategorinin `#0F6B70` biçimindeki rengi.
  final String renk;
  final double genislik;
  final double yukseklik;

  @override
  Widget build(BuildContext context) {
    final gorsel = this.gorsel;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: genislik,
        height: yukseklik,
        child: gorsel == null
            ? _Yedek(Renkler.koddan(renk))
            : Image.asset(
                'assets/gorsel/$gorsel',
                fit: BoxFit.cover,
                // Ürünün adı yanında yazar, ekran okuyucunun ayrıca okumasına gerek yoktur.
                excludeFromSemantics: true,
                cacheWidth: genislik.isFinite
                    ? (genislik * MediaQuery.devicePixelRatioOf(context) * 1.5)
                          .round()
                    : null,
                errorBuilder: (_, _, _) => _Yedek(Renkler.koddan(renk)),
              ),
      ),
    );
  }
}

class _Yedek extends StatelessWidget {
  const _Yedek(this.renk);

  final Color renk;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: renk.withValues(alpha: 0.1),
    child: Icon(Icons.medical_services_outlined, size: 32, color: renk),
  );
}
