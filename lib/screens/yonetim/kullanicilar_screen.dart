import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../models/hesap_durumu.dart';
import '../../models/kullanici.dart';
import '../../models/rol.dart';
import '../../providers/yonetim_provider.dart';
import '../../widgets/arama_kutusu.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/devam_gostergesi.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/suzgec_alani.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/uygulama_iskeleti.dart';

const _sekmeler = <HesapDurumu, ({String ad, String bosMesaji})>{
  HesapDurumu.beklemede: (
    ad: 'Onay bekleyen',
    bosMesaji: 'Onay bekleyen hesap yok.',
  ),
  HesapDurumu.onayli: (ad: 'Onaylı', bosMesaji: 'Onaylı hesap yok.'),
  HesapDurumu.askida: (ad: 'Askıda', bosMesaji: 'Askıda hesap yok.'),
};

/// E25
class KullanicilarScreen extends ConsumerStatefulWidget {
  const KullanicilarScreen({
    this.sekme = HesapDurumu.beklemede,
    this.rol,
    super.key,
  });

  /// İlk açılan sekme ve rol süzgeci.
  final HesapDurumu sekme;
  final Rol? rol;

  @override
  ConsumerState<KullanicilarScreen> createState() => _KullanicilarScreenState();
}

class _KullanicilarScreenState extends ConsumerState<KullanicilarScreen> {
  // Sekme değişince arama ve süzgeç korunur.
  final _arama = TextEditingController();
  late Rol? _rol = widget.rol;

  @override
  void dispose() {
    _arama.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bekleyen = ref.watch(bekleyenHesapProvider).value ?? 0;
    return DefaultTabController(
      length: _sekmeler.length,
      initialIndex: _sekmeler.keys.toList().indexOf(widget.sekme),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kullanıcılar'),
          actions: const [BildirimZili()],
          bottom: TabBar(
            // Büyük yazıda üç ad yan yana sığmaz, o zaman çubuk kayar.
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            tabs: [
              for (final MapEntry(key: durum, value: (:ad, bosMesaji: _))
                  in _sekmeler.entries)
                Tab(
                  text: durum == HesapDurumu.beklemede && bekleyen > 0
                      ? '$ad ($bekleyen)'
                      : ad,
                ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final MapEntry(key: durum, value: (ad: _, :bosMesaji))
                in _sekmeler.entries)
              _Liste(
                durum: durum,
                bosMesaji: bosMesaji,
                arama: _arama,
                rol: _rol,
                aramaDegisti: () => setState(() {}),
                rolSecildi: (rol) => setState(() => _rol = rol),
                temizle: () => setState(() {
                  _arama.clear();
                  _rol = null;
                }),
              ),
          ],
        ),
      ),
    );
  }
}

class _Liste extends ConsumerWidget {
  const _Liste({
    required this.durum,
    required this.bosMesaji,
    required this.arama,
    required this.rol,
    required this.aramaDegisti,
    required this.rolSecildi,
    required this.temizle,
  });

  final HesapDurumu durum;
  final String bosMesaji;
  final TextEditingController arama;
  final Rol? rol;
  final VoidCallback aramaDegisti;
  final ValueChanged<Rol?> rolSecildi;
  final VoidCallback temizle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saglayici = kullanicilarProvider(durum);
    final liste = ref.watch(saglayici);
    final sayfalar = liste.gosterilen;
    final yuklenen = sayfalar?.kayitlar ?? const <Kullanici>[];
    final devamiVar = sayfalar?.devamiVar ?? false;
    // Az sonuç kalınca listenin sonu ekrana girer, kalan sayfalar kendiliğinden okunup süzülür.
    final bulunan = yuklenen.suz(arama: arama.text, rol: rol);

    return KartListesi(
      yenile: () {
        ref.invalidate(bekleyenHesapProvider);
        return ref.refresh(saglayici.future);
      },
      ust: [
        AramaKutusu(
          etiket: 'Ad, kuruluş veya e-posta ara',
          kontrolcu: arama,
          degisti: aramaDegisti,
        ),
        SuzgecAlani(
          etiket: 'Rol',
          secenekler: {for (final rol in Rol.values) rol: rol.ad},
          secili: rol,
          secildi: rolSecildi,
        ),
        UcDurum(
          durum: liste,
          yenile: () => ref.invalidate(saglayici),
          bosMu: (_) => bulunan.isEmpty && !devamiVar,
          bosDurum: yuklenen.isEmpty
              ? BosDurum(mesaj: bosMesaji)
              : BosDurum(
                  mesaj: 'Bu süzgeçlere uyan hesap yok.',
                  simge: Icons.search_off,
                  dugme: OutlinedButton(
                    onPressed: temizle,
                    child: const Text('Süzgeçleri temizle'),
                  ),
                ),
          // Kartlar aşağıda, yalnızca ekrana girince çizilir.
          icerik: (_) => const SizedBox.shrink(),
        ),
      ],
      gruplar: [
        (
          baslik: null,
          kartlar: [
            for (final kullanici in bulunan) _KullaniciKarti(kullanici),
          ],
        ),
      ],
      alt: [
        if (devamiVar)
          DevamGostergesi(
            key: ValueKey((durum, yuklenen.length)),
            hata: sayfalar!.devamHatasi,
            yukle: () => ref.read(saglayici.notifier).devaminiYukle(),
          ),
      ],
    );
  }
}

class _KullaniciKarti extends StatelessWidget {
  const _KullaniciKarti(this.kullanici);

  final Kullanici kullanici;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final soluk = tema.textTheme.bodyMedium?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey(kullanici.id),
        onTap: () => context.push('/yonetim/kullanicilar/${kullanici.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              // Liste kişi adına göre sıralıdır, bu yüzden başlıkta o yazar.
              Text(
                kullanici.adSoyad,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tema.textTheme.titleMedium,
              ),
              // Denetçide ve yöneticide yoktur.
              if (kullanici.kurulusAdi case final kurulus?)
                Text(kurulus, maxLines: 2, overflow: TextOverflow.ellipsis),
              Text(
                kullanici.eposta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: soluk,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  BilgiEtiketi(kullanici.rol.ad),
                  if (kullanici.durum == HesapDurumu.beklemede)
                    Text(
                      'Kayıt: ${tarihYaz(kullanici.olusturuldu)}',
                      style: soluk,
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
