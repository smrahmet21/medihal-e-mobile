import 'package:material_ui/material_ui.dart';

import '../core/bicim.dart';

/// Dokununca takvim açan form alanı.
class TarihAlani extends StatelessWidget {
  const TarihAlani({
    required this.etiket,
    required this.ilkDeger,
    required this.enErken,
    required this.secildi,
    required this.kontrol,
    super.key,
  });

  final String etiket;
  final DateTime? ilkDeger;

  /// Takvimde bundan önceki günler seçilemez.
  final DateTime enErken;
  final ValueChanged<DateTime> secildi;
  final FormFieldValidator<DateTime> kontrol;

  Future<void> _sec(FormFieldState<DateTime> alan) async {
    final secili = alan.value;
    final tarih = await showDatePicker(
      context: alan.context,
      helpText: etiket,
      initialDate: secili == null || secili.isBefore(enErken)
          ? enErken
          : secili,
      firstDate: enErken,
      lastDate: DateTime(2100, 12, 31), // G8
    );
    if (tarih == null || !alan.mounted) return;
    // Kontrol iki tarihi birlikte karşılaştırır, form haber almadan önce değer yerine yazılmalıdır.
    secildi(tarih);
    alan.didChange(tarih);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      initialValue: ilkDeger,
      validator: kontrol,
      builder: (alan) => MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () => _sec(alan),
            child: InputDecorator(
              isEmpty: alan.value == null,
              decoration: InputDecoration(
                labelText: etiket,
                errorText: alan.errorText,
                suffixIcon: const Icon(Icons.calendar_today_outlined),
              ),
              child: switch (alan.value) {
                null => null,
                final tarih => Text(tarihYaz(tarih)),
              },
            ),
          ),
        ),
      ),
    );
  }
}
