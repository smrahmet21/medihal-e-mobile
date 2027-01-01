import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../models/firma.dart';
import '../../providers/firma_provider.dart';
import '../../widgets/arama_kutusu.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/suzgec_alani.dart';
import '../../widgets/uc_durum.dart';

/// E08
class FirmalarScreen extends ConsumerStatefulWidget {
  const FirmalarScreen({super.key});

  @override
  ConsumerState<FirmalarScreen> createState() => _FirmalarScreenState();
}

class _FirmalarScreenState extends ConsumerState<FirmalarScreen> {
  final _arama = TextEditingController();
  int? _kategoriId;
  int? _sehirId;

  @override
  void dispose() {
    _arama.dispose();
    super.dispose();
  }

  void _temizle() => setState(() {
    _arama.clear();
    _kategoriId = null;
    _sehirId = null;
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Firmalar')),
      body: UcDurum(
        durum: ref.watch(firmalarProvider),
        yenile: () => ref.invalidate(firmalarProvider),
        bosMu: (firmalar) => firmalar.isEmpty,
        bosDurum: const BosDurum(mesaj: 'Henüz kayıtlı firma yok.'),
        icerik: (firmalar) {
          // Seçenekler listedeki firmalardan çıkar, böylece firması olmayan şehir listelenmez.
          final kategoriler = _adaGore({
            for (final firma in firmalar)
              for (final kategori in firma.kategoriler)
                kategori.id: kategori.ad,
          });
          final sehirler = _adaGore({
            for (final firma in firmalar) firma.sehirId: firma.sehirAdi,
          });
          // Liste yenilenince seçili değer seçeneklerden çıkmış olabilir.
          final kategoriId = kategoriler.containsKey(_kategoriId)
              ? _kategoriId
              : null;
          final sehirId = sehirler.containsKey(_sehirId) ? _sehirId : null;
          final bulunan = firmalar.suz(
            arama: _arama.text,
            kategoriId: kategoriId,
            sehirId: sehirId,
          );
          return KartListesi(
            yenile: () => ref.refresh(firmalarProvider.future),
            ust: [
              AramaKutusu(
                etiket: 'Firma ara',
                kontrolcu: _arama,
                degisti: () => setState(() {}),
              ),
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: SuzgecAlani(
                      etiket: 'Kategori',
                      secenekler: kategoriler,
                      secili: kategoriId,
                      secildi: (id) => setState(() => _kategoriId = id),
                    ),
                  ),
                  Expanded(
                    child: SuzgecAlani(
                      etiket: 'Şehir',
                      secenekler: sehirler,
                      secili: sehirId,
                      secildi: (id) => setState(() => _sehirId = id),
                    ),
                  ),
                ],
              ),
              if (bulunan.isEmpty)
                BosDurum(
                  mesaj: 'Bu süzgeçlere uyan firma yok.',
                  simge: Icons.search_off,
                  dugme: OutlinedButton(
                    onPressed: _temizle,
                    child: const Text('Süzgeçleri temizle'),
                  ),
                ),
            ],
            gruplar: [
              (
                baslik: null,
                kartlar: [for (final firma in bulunan) _FirmaKarti(firma)],
              ),
            ],
          );
        },
      ),
    );
  }

  Map<int, String> _adaGore(Map<int, String> adlar) => Map.fromEntries(
    adlar.entries.toList()..sort((a, b) => turkceKarsilastir(a.value, b.value)),
  );
}

class _FirmaKarti extends StatelessWidget {
  const _FirmaKarti(this.firma);

  final Firma firma;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/firmalar/${firma.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(
                firma.ad,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tema.textTheme.titleMedium,
              ),
              Text(
                '${firma.sehirAdi}, ${firma.urunSayisi} ürün',
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
              if (firma.kategoriler.isNotEmpty)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final kategori in firma.kategoriler)
                      KategoriEtiketi(ad: kategori.ad, renk: kategori.renk),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
