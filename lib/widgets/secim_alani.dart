import 'package:material_ui/material_ui.dart';

typedef Secenek<T> = ({T deger, String baslik, String? aciklama});

/// Formda seçeneklerden birini işaretleten alan. Seçim yapılmadan form gönderilemez.
class SecimAlani<T extends Object> extends StatelessWidget {
  const SecimAlani({
    required this.secenekler,
    required this.onChanged,
    required this.bosMesaji,
    this.secili,
    super.key,
  });

  final List<Secenek<T>> secenekler;
  final ValueChanged<T?> onChanged;
  final String bosMesaji;
  final T? secili;

  @override
  Widget build(BuildContext context) => FormField<T>(
    initialValue: secili,
    validator: (deger) => deger == null ? bosMesaji : null,
    builder: (alan) => RadioGroup<T>(
      groupValue: alan.value,
      onChanged: (deger) {
        onChanged(deger);
        alan.didChange(deger);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (:deger, :baslik, :aciklama) in secenekler)
            RadioListTile<T>(
              key: ValueKey(deger),
              value: deger,
              title: Text(baslik),
              subtitle: aciklama == null ? null : Text(aciklama),
              contentPadding: EdgeInsets.zero,
            ),
          if (alan.errorText case final hata?)
            Text(
              hata,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
  );
}
