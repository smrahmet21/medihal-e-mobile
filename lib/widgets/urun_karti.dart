import 'package:material_ui/material_ui.dart';

import '../models/urun.dart';
import 'etiketler.dart';
import 'kart_listesi.dart';

/// [ac] verilirse karta dokunulabilir ve açıklama iki satırla kısaltılır.
class UrunKarti extends StatelessWidget {
  const UrunKarti(this.urun, {this.ac, super.key});

  final Urun urun;
  final VoidCallback? ac;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ac,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      urun.ad,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium,
                    ),
                    Text(
                      urun.aciklama,
                      maxLines: ac == null ? null : 2,
                      overflow: ac == null ? null : TextOverflow.ellipsis,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (ac != null)
                Icon(
                  Icons.chevron_right,
                  color: tema.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ürünleri kategori başlıkları altında toplar. Sıra, [urunler] listesindeki sıradır.
List<KartGrubu> urunGruplari(
  List<Urun> urunler, {
  void Function(Urun urun)? ac,
}) {
  final gruplar = <int, List<Urun>>{};
  for (final urun in urunler) {
    gruplar.putIfAbsent(urun.kategori.id, () => []).add(urun);
  }
  return [
    for (final grup in gruplar.values)
      (
        baslik: _KategoriBasligi(grup),
        kartlar: [
          for (final urun in grup)
            UrunKarti(urun, ac: ac == null ? null : () => ac(urun)),
        ],
      ),
  ];
}

class _KategoriBasligi extends StatelessWidget {
  const _KategoriBasligi(this.urunler);

  final List<Urun> urunler;

  @override
  Widget build(BuildContext context) {
    final kategori = urunler.first.kategori;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          spacing: 8,
          children: [
            Flexible(
              child: KategoriEtiketi(ad: kategori.ad, renk: kategori.renk),
            ),
            Text('${urunler.length} ürün'),
          ],
        ),
      ),
    );
  }
}
