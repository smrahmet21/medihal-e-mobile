import 'package:material_ui/material_ui.dart';

import '../core/hatalar.dart';
import 'hata_kutusu.dart';
import 'onay_penceresi.dart';
import 'tehlikeli_dugme.dart';

/// Formun gönderme dışındaki işlemi, örneğin silme. Kullanıcı [onay] penceresinde kabul ederse çalışır.
typedef IkinciIslem = ({
  String metin,
  OnayPenceresi onay,
  Future<void> Function() calistir,
});

/// Başarılı işlemden sonra formu kapatır, sonucu önceki sayfada gösterir.
/// [sonuc] verilirse sayfayı açan `push` çağrısı onu alır.
void formuKapat(BuildContext context, String mesaj, {Object? sonuc}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mesaj)));
  Navigator.pop(context, sonuc);
}

/// Bütün formların ortak yerleşimi ve gönderme davranışı (docs/05 "Formlar").
///
/// Alanlar kontrol edildikten sonra [gonder] çağrılır. Fırlattığı hata üstteki kutuda görünür,
/// yazılanlar silinmez. Başarılı gönderimden sonra nereye gidileceğine [gonder] karar verir.
class FormSayfasi extends StatefulWidget {
  const FormSayfasi({
    required this.gonderMetni,
    required this.gonder,
    required this.alanlar,
    this.onay,
    this.ikinciIslem,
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

  /// Alanlar uygunsa göndermeden önce sorulur. Geri alınamayan gönderimde kullanılır.
  final OnayPenceresi Function()? onay;

  /// Alanları kontrol etmez, hatası aynı kutuda görünür. Biri sürerken iki düğme de kapalıdır.
  final IkinciIslem? ikinciIslem;

  /// Alanların üstündeki ve düğmelerin altındaki isteğe bağlı parçalar.
  final Widget? ust;
  final Widget? alt;

  /// Değiştirilmiş form kapatılırken sorulsun mu?
  final bool kapatirkenSor;

  @override
  State<FormSayfasi> createState() => _FormSayfasiState();
}

enum _Islem { gonder, ikinci }

class _FormSayfasiState extends State<FormSayfasi> {
  final _form = GlobalKey<FormState>();
  final _kaydirma = ScrollController();
  var _degisti = false;
  _Islem? _suren;
  Object? _hata;

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final hatalilar = _form.currentState!.validateGranularly();
    if (hatalilar.isNotEmpty) {
      await Scrollable.ensureVisible(
        hatalilar.first.context,
        alignment: 0.2,
        duration: const Duration(milliseconds: 250),
      );
      return;
    }
    if (widget.onay?.call() case final onay?) {
      if (!await onay.sor(context) || !mounted) return;
    }
    await _calistir(_Islem.gonder, widget.gonder);
  }

  Future<void> _ikinci(IkinciIslem islem) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (await islem.onay.sor(context) && mounted) {
      await _calistir(_Islem.ikinci, islem.calistir);
    }
  }

  Future<void> _calistir(_Islem islem, Future<void> Function() calistir) async {
    setState(() {
      _suren = islem;
      _hata = null;
    });
    try {
      await calistir();
    } on Object catch (hata) {
      if (mounted) {
        setState(() => _hata = hata);
        _kaydirma.jumpTo(0);
      }
      // Tanınmayan hata programlama hatasıdır, geliştirirken görülmesi gerekir.
      if (hata is! UygulamaHatasi) rethrow;
    } finally {
      if (mounted) setState(() => _suren = null);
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
      canPop: _suren == null && !(widget.kapatirkenSor && _degisti),
      onPopInvokedWithResult: (kapandi, _) {
        if (!kapandi && _suren == null) _kapat();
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
                        onPressed: _suren == null ? _gonder : null,
                        child: _dugmeIci(_Islem.gonder, widget.gonderMetni),
                      ),
                      if (widget.ikinciIslem case final islem?)
                        TehlikeliDugme(
                          onPressed: _suren == null
                              ? () => _ikinci(islem)
                              : null,
                          child: _dugmeIci(_Islem.ikinci, islem.metin),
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

  Widget _dugmeIci(_Islem islem, String metin) => _suren == islem
      ? const SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            semanticsLabel: 'Gönderiliyor',
          ),
        )
      : Text(metin);
}
