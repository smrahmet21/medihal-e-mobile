import 'package:material_ui/material_ui.dart';

import '../core/hatalar.dart';
import 'hata_kutusu.dart';
import 'onay_penceresi.dart';

/// Bütün formların ortak yerleşimi ve gönderme davranışı (docs/05 "Formlar").
///
/// Alanlar kontrol edildikten sonra [gonder] çağrılır. Fırlattığı hata üstteki kutuda görünür,
/// yazılanlar silinmez. Başarılı gönderimden sonra nereye gidileceğine [gonder] karar verir.
class FormSayfasi extends StatefulWidget {
  const FormSayfasi({
    required this.gonderMetni,
    required this.gonder,
    required this.alanlar,
    this.baslik,
    this.ust,
    this.alt,
    this.kapatirkenSor = true,
    super.key,
  });

  /// Üst çubuktaki başlık. Verilmezse üst çubuk çizilmez.
  final String? baslik;
  final String gonderMetni;
  final Future<void> Function() gonder;
  final List<Widget> alanlar;

  /// Alanların üstündeki ve gönder düğmesinin altındaki isteğe bağlı parçalar.
  final Widget? ust;
  final Widget? alt;

  /// Değiştirilmiş form kapatılırken sorulsun mu?
  final bool kapatirkenSor;

  @override
  State<FormSayfasi> createState() => _FormSayfasiState();
}

class _FormSayfasiState extends State<FormSayfasi> {
  final _form = GlobalKey<FormState>();
  final _kaydirma = ScrollController();
  var _degisti = false;
  var _gonderiliyor = false;
  Object? _hata;

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    FocusScope.of(context).unfocus();
    final hatalilar = _form.currentState!.validateGranularly();
    if (hatalilar.isNotEmpty) {
      await Scrollable.ensureVisible(
        hatalilar.first.context,
        alignment: 0.2,
        duration: const Duration(milliseconds: 250),
      );
      return;
    }
    setState(() {
      _gonderiliyor = true;
      _hata = null;
    });
    try {
      await widget.gonder();
    } on Object catch (hata) {
      if (mounted) {
        setState(() => _hata = hata);
        _kaydirma.jumpTo(0);
      }
      // Tanınmayan hata programlama hatasıdır, geliştirirken görülmesi gerekir.
      if (hata is! UygulamaHatasi) rethrow;
    } finally {
      if (mounted) setState(() => _gonderiliyor = false);
    }
  }

  Future<void> _kapat() async {
    final kapatilsin = await const OnayPenceresi(
      baslik: 'Yazdıklarınız silinsin mi?',
      mesaj: 'Bu sayfadan çıkarsanız yaptığınız değişiklikler kaydedilmez.',
      onayMetni: 'Çık',
      vazgecMetni: 'Devam et',
    ).sor(context);
    if (kapatilsin && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final hata = _hata;
    return PopScope(
      canPop: !_gonderiliyor && !(widget.kapatirkenSor && _degisti),
      onPopInvokedWithResult: (kapandi, _) {
        if (!kapandi && !_gonderiliyor) _kapat();
      },
      child: Scaffold(
        appBar: widget.baslik == null
            ? null
            : AppBar(title: Text(widget.baslik!)),
        body: SafeArea(
          child: SingleChildScrollView(
            controller: _kaydirma,
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Form(
                  key: _form,
                  // Hata gönderince görünür, alan düzeltilince kendiliğinden silinir.
                  autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                  onChanged: () {
                    if (!_degisti) setState(() => _degisti = true);
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      ?widget.ust,
                      if (hata != null) HataKutusu(hata: hata),
                      ...widget.alanlar,
                      FilledButton(
                        onPressed: _gonderiliyor ? null : _gonder,
                        child: _gonderiliyor
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  semanticsLabel: 'Gönderiliyor',
                                ),
                              )
                            : Text(widget.gonderMetni),
                      ),
                      ?widget.alt,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
