import 'package:material_ui/material_ui.dart';

import '../core/hatalar.dart';
import 'hata_kutusu.dart';

/// Gerekçe yazılarak onaylanan, geri alınamayan işlemler.
///
/// [gonder] hata verirse mesajı görünür, pencere ve yazılanlar yerinde kalır.
class NedenPenceresi extends StatefulWidget {
  const NedenPenceresi({
    required this.baslik,
    required this.mesaj,
    required this.etiket,
    required this.yardim,
    required this.kontrol,
    required this.onayMetni,
    required this.gonder,
    super.key,
  });

  final String baslik;
  final String mesaj;
  final String etiket;
  final String yardim;
  final FormFieldValidator<String> kontrol;
  final String onayMetni;
  final Future<void> Function(String neden) gonder;

  /// İşlem tamamlandıysa `true` döner.
  Future<bool> sor(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        // Pencerenin dışına yanlışlıkla dokununca yazılanlar silinmesin.
        barrierDismissible: false,
        builder: (_) => this,
      ) ??
      false;

  @override
  State<NedenPenceresi> createState() => _NedenPenceresiState();
}

class _NedenPenceresiState extends State<NedenPenceresi> {
  final _form = GlobalKey<FormState>();
  final _neden = TextEditingController();
  var _gonderiliyor = false;
  Object? _hata;

  @override
  void dispose() {
    _neden.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _gonderiliyor = true;
      _hata = null;
    });
    try {
      await widget.gonder(_neden.text.trim());
      if (mounted) Navigator.pop(context, true);
    } on UygulamaHatasi catch (hata) {
      if (mounted) setState(() => _hata = hata);
    } finally {
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_gonderiliyor,
      child: AlertDialog(
        title: Text(widget.baslik),
        scrollable: true,
        content: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(widget.mesaj),
              if (_hata case final hata?) HataKutusu(hata: hata),
              TextFormField(
                controller: _neden,
                enabled: !_gonderiliyor,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 6,
                validator: widget.kontrol,
                decoration: InputDecoration(
                  labelText: widget.etiket,
                  helperText: widget.yardim,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _gonderiliyor ? null : () => Navigator.pop(context),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: _gonderiliyor ? null : _gonder,
            child: Text(widget.onayMetni),
          ),
        ],
      ),
    );
  }
}
