import 'package:material_ui/material_ui.dart';

/// Göster/gizle düğmesi olan şifre alanı.
class SifreAlani extends StatefulWidget {
  const SifreAlani({
    required this.etiket,
    required this.kontrolcu,
    required this.dogrula,
    required this.ipucu,
    this.yardim,
    super.key,
  });

  final String etiket;
  final TextEditingController kontrolcu;
  final FormFieldValidator<String> dogrula;

  /// Telefonun şifre kaydedicisi için [AutofillHints] değeri.
  final String ipucu;
  final String? yardim;

  @override
  State<SifreAlani> createState() => _SifreAlaniState();
}

class _SifreAlaniState extends State<SifreAlani> {
  var _gizli = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.kontrolcu,
      obscureText: _gizli,
      enableSuggestions: false,
      autocorrect: false,
      keyboardType: TextInputType.visiblePassword,
      autofillHints: [widget.ipucu],
      validator: widget.dogrula,
      decoration: InputDecoration(
        labelText: widget.etiket,
        helperText: widget.yardim,
        suffixIcon: IconButton(
          tooltip: _gizli ? 'Şifreyi göster' : 'Şifreyi gizle',
          onPressed: () => setState(() => _gizli = !_gizli),
          icon: Icon(
            _gizli ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
    );
  }
}
