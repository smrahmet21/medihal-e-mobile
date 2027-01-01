import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/katalog_provider.dart';
import 'uc_durum.dart';

/// 81 ilden birini seçtiren form alanı.
class SehirAlani extends ConsumerWidget {
  const SehirAlani({required this.secili, required this.secildi, super.key});

  final int? secili;
  final ValueChanged<int?> secildi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return UcDurum(
      durum: ref.watch(sehirlerProvider),
      yenile: () => ref.invalidate(sehirlerProvider),
      icerik: (sehirler) => DropdownButtonFormField<int>(
        key: const ValueKey('sehir'),
        initialValue: secili,
        isExpanded: true,
        menuMaxHeight: 400,
        onChanged: secildi,
        validator: (id) => id == null ? 'Listeden bir şehir seçin.' : null,
        decoration: const InputDecoration(labelText: 'Şehir'),
        items: [
          for (final sehir in sehirler)
            DropdownMenuItem(
              key: ValueKey(sehir.id),
              value: sehir.id,
              child: Text(sehir.ad),
            ),
        ],
      ),
    );
  }
}
