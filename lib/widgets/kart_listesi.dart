import 'package:material_ui/material_ui.dart';

/// Bir başlığın altındaki kartlar. Gruplanmayan liste başlıksız tek gruptur.
typedef KartGrubu = ({Widget? baslik, List<Widget> kartlar});

/// Aşağı çekince yenilenen kart listesi. 600 dp ve üstünde iki sütun olur (docs/05 "Ekran boyutları").
class KartListesi extends StatelessWidget {
  const KartListesi({
    required this.yenile,
    required this.gruplar,
    this.ust = const [],
    this.alt = const [],
    this.altBosluk = 16,
    super.key,
  });

  /// Alttaki düğmenin son kartı örtmemesi için [altBosluk] değeri.
  static const dugmePayi = 96.0;

  final Future<void> Function() yenile;
  final List<KartGrubu> gruplar;

  /// Kartların üstündeki parçalar, örneğin arama kutusu. Listeyle birlikte kayar.
  final List<Widget> ust;

  /// Kartların altındaki parçalar, örneğin sonraki sayfanın göstergesi. Sıra onlara gelince çizilir.
  final List<Widget> alt;
  final double altBosluk;

  Future<void> _yenile() async {
    try {
      await yenile();
    } on Object {
      // Sağlayıcı hata durumuna geçti, mesajı UcDurum gösterir.
    }
  }

  @override
  Widget build(BuildContext context) {
    final genis = MediaQuery.sizeOf(context).width >= 600;
    final satirlar = [
      ...ust,
      for (final grup in gruplar) ...[
        ?grup.baslik,
        ...(genis ? _ikiserli(grup.kartlar) : grup.kartlar),
      ],
      ...alt,
    ];
    return RefreshIndicator(
      onRefresh: _yenile,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        // Alt çubuğu olmayan sayfalarda liste telefonun gezinme çubuğunun altına uzanır.
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          altBosluk + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: satirlar.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, sira) => satirlar[sira],
      ),
    );
  }

  Iterable<Widget> _ikiserli(List<Widget> kartlar) sync* {
    for (var i = 0; i < kartlar.length; i += 2) {
      yield IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Expanded(child: kartlar[i]),
            Expanded(
              child: i + 1 < kartlar.length
                  ? kartlar[i + 1]
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
  }
}
