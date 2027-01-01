import 'package:material_ui/material_ui.dart';

/// Listeyi daraltan seçim kutusu. İlk seçenek süzgeci kaldırır.
class SuzgecAlani extends StatelessWidget {
  const SuzgecAlani({
    required this.etiket,
    required this.secenekler,
    required this.secili,
    required this.secildi,
    super.key,
  });

  final String etiket;

  /// Kimlik ve görünen ad, gösterilecek sırada.
  final Map<int, String> secenekler;

  /// Seçeneklerden biri veya `null`.
  final int? secili;
  final ValueChanged<int?> secildi;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int?>(
      initialValue: secili,
      isExpanded: true,
      menuMaxHeight: 400,
      onChanged: secildi,
      decoration: InputDecoration(labelText: etiket),
      items: [
        const DropdownMenuItem(child: Text('Hepsi')),
        for (final MapEntry(key: id, value: ad) in secenekler.entries)
          DropdownMenuItem(
            value: id,
            child: Text(ad, overflow: TextOverflow.ellipsis),
          ),
      ],
    );
  }
}
