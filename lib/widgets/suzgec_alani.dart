import 'package:material_ui/material_ui.dart';

/// Listeyi daraltan seçim kutusu. İlk seçenek süzgeci kaldırır.
class SuzgecAlani<T extends Object> extends StatelessWidget {
  const SuzgecAlani({
    required this.etiket,
    required this.secenekler,
    required this.secili,
    required this.secildi,
    super.key,
  });

  final String etiket;

  /// Değer ve görünen ad, gösterilecek sırada.
  final Map<T, String> secenekler;

  /// Seçeneklerden biri veya `null`.
  final T? secili;
  final ValueChanged<T?> secildi;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T?>(
      initialValue: secili,
      isExpanded: true,
      menuMaxHeight: 400,
      onChanged: secildi,
      decoration: InputDecoration(labelText: etiket),
      items: [
        const DropdownMenuItem(child: Text('Hepsi')),
        for (final MapEntry(key: deger, value: ad) in secenekler.entries)
          DropdownMenuItem(
            value: deger,
            child: Text(ad, overflow: TextOverflow.ellipsis),
          ),
      ],
    );
  }
}
