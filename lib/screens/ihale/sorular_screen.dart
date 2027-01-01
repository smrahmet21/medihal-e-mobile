import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/dogrulama.dart';
import '../../models/ihale_sorusu.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/soru_provider.dart';
import '../../widgets/alt_islemler.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/form_sayfasi.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/uc_durum.dart';

/// E07. Soruyu hangi firmanın sorduğu hiçbir rolde görünmez (G24).
class SorularScreen extends ConsumerWidget {
  const SorularScreen({required this.ihaleId, super.key});

  final String ihaleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ihale = ihaleDetayiProvider(ihaleId);
    final sorular = sorularProvider(ihaleId);
    final izin = ref.watch(soruIzniProvider(ihaleId));

    return Scaffold(
      appBar: AppBar(title: const Text('İhale Soruları')),
      bottomNavigationBar: AltIslemler(
        mesaj: izin.sorabilir
            ? 'Sorunuzu herkes görür, adınız görünmez.'
            : null,
        dugmeler: [
          if (izin.sorabilir)
            FilledButton(
              onPressed: () => formuAlttanAc(context, _SoruFormu(ihaleId)),
              child: const Text('Soru sor'),
            ),
        ],
      ),
      body: UcDurum(
        durum: ref.watch(ihale),
        yenile: () => ref.invalidate(ihale),
        icerik: (detay) => UcDurum(
          durum: ref.watch(sorular),
          yenile: () => ref.invalidate(sorular),
          bosMu: (kayitlar) => kayitlar.isEmpty,
          bosDurum: const BosDurum(
            mesaj: 'Henüz soru sorulmadı.',
            simge: Icons.forum_outlined,
          ),
          icerik: (kayitlar) => KartListesi(
            yenile: () {
              ref.invalidate(ihale);
              return ref.refresh(sorular.future);
            },
            ust: [
              Text(
                detay.ihale.baslik,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
            gruplar: [
              (
                baslik: null,
                kartlar: [
                  for (final soru in kayitlar)
                    _SoruKarti(
                      soru,
                      yanitla: izin.yanitlayabilir
                          ? () => formuAlttanAc(
                              context,
                              _YanitFormu(ihaleId, soru),
                            )
                          : null,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoruKarti extends StatelessWidget {
  const _SoruKarti(this.kayit, {required this.yanitla});

  final IhaleSorusu kayit;

  /// Soruyu yanıtlayamayan kullanıcıda `null`.
  final VoidCallback? yanitla;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final soluk = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            if (kayit.benim) const BilgiEtiketi('Sizin sorunuz'),
            Text(kayit.soru, style: tema.textTheme.titleSmall),
            Text(zamanYaz(kayit.soruldu), style: soluk),
            const Divider(),
            if (kayit.yanit case final yanit?) ...[
              Text('Yanıt', style: tema.textTheme.labelLarge),
              Text(yanit),
              Text(zamanYaz(kayit.yanitlandi!), style: soluk),
            ] else ...[
              const UyariEtiketi('Yanıt bekleniyor'),
              if (yanitla != null)
                OutlinedButton(
                  onPressed: yanitla,
                  child: const Text('Yanıtla'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SoruFormu extends ConsumerStatefulWidget {
  const _SoruFormu(this.ihaleId);

  final String ihaleId;

  @override
  ConsumerState<_SoruFormu> createState() => _SoruFormuState();
}

class _SoruFormuState extends ConsumerState<_SoruFormu> {
  final _soru = TextEditingController();

  @override
  void dispose() {
    _soru.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    await ref
        .read(sorularProvider(widget.ihaleId).notifier)
        .sor(_soru.text.trim());
    if (mounted) formuKapat(context, 'Sorunuz gönderildi.');
  }

  @override
  Widget build(BuildContext context) => FormSayfasi(
    alttan: true,
    baslik: 'Soru sor',
    gonderMetni: 'Soruyu gönder',
    gonder: _gonder,
    ust: const Text(
      'Sorunuzu herkes görür, adınız görünmez. Fiyat ve firma bilgisi yazmayın.',
    ),
    alanlar: [
      TextFormField(
        controller: _soru,
        minLines: 2,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        validator: Dogrulama.soru,
        decoration: const InputDecoration(
          labelText: 'Soru',
          helperText: '10-500 karakter.',
        ),
      ),
    ],
  );
}

class _YanitFormu extends ConsumerStatefulWidget {
  const _YanitFormu(this.ihaleId, this.soru);

  final String ihaleId;
  final IhaleSorusu soru;

  @override
  ConsumerState<_YanitFormu> createState() => _YanitFormuState();
}

class _YanitFormuState extends ConsumerState<_YanitFormu> {
  final _yanit = TextEditingController();

  @override
  void dispose() {
    _yanit.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    await ref
        .read(sorularProvider(widget.ihaleId).notifier)
        .yanitla(widget.soru.id, _yanit.text.trim());
    if (mounted) formuKapat(context, 'Yanıtınız gönderildi.');
  }

  @override
  Widget build(BuildContext context) => FormSayfasi(
    alttan: true,
    baslik: 'Soruyu yanıtla',
    gonderMetni: 'Yanıtı gönder',
    gonder: _gonder,
    onay: () => const OnayPenceresi(
      baslik: 'Yanıt gönderilsin mi?',
      mesaj: 'Yanıtı herkes görür ve sonradan değiştirilemez.',
      onayMetni: 'Gönder',
    ),
    ust: Text(widget.soru.soru),
    alanlar: [
      TextFormField(
        controller: _yanit,
        minLines: 2,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        validator: Dogrulama.yanit,
        decoration: const InputDecoration(
          labelText: 'Yanıt',
          helperText: '1-1000 karakter.',
        ),
      ),
    ],
  );
}
