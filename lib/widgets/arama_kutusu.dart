import 'package:material_ui/material_ui.dart';

/// Liste ekranlarının üstündeki arama alanı.
class AramaKutusu extends StatelessWidget {
  const AramaKutusu({
    required this.etiket,
    required this.kontrolcu,
    required this.degisti,
    super.key,
  });

  final String etiket;
  final TextEditingController kontrolcu;

  /// Yazı her değiştiğinde ve temizlenince çağrılır.
  final VoidCallback degisti;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: kontrolcu,
      builder: (context, _) => TextField(
        controller: kontrolcu,
        onChanged: (_) => degisti(),
        // Odak kalsaydı açılan kayıttan geri dönünce klavye kendiliğinden açılırdı.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          labelText: etiket,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: kontrolcu.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Aramayı temizle',
                  onPressed: () {
                    kontrolcu.clear();
                    degisti();
                  },
                  icon: const Icon(Icons.close),
                ),
        ),
      ),
    );
  }
}
