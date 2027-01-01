import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/yetkiler.dart';
import '../../models/ihale.dart';
import '../../models/rol.dart';
import '../../providers/ana_sayfa_provider.dart';
import '../../providers/ihale_provider.dart';
import '../../providers/oturum_provider.dart';
import '../../providers/profil_provider.dart';
import '../../providers/urun_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/ihale_karti.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/sayi_karti.dart';
import '../../widgets/uc_durum.dart';
import '../../widgets/uygulama_iskeleti.dart';

typedef _Kart = ({
  String baslik,

  /// `ana_sayfa_ozeti` yanıtındaki alan.
  String alan,

  /// Dokununca açılan ekran ve süzgeci.
  String adres,

  /// Adresin istediği yetkiye ek olarak gereken.
  String? yetki,
});

typedef _Kisayol = ({String ad, String adres, IconData simge});

typedef _Icerik = ({
  List<_Kart> kartlar,

  /// İlk kart kullanıcıdan iş mi bekliyor? Denetçi hiçbir şeyi değiştiremez, işi beklemez.
  bool ilkiBekleyenIs,
  List<_Kisayol> kisayollar,
  String listeBasligi,
  String bosMesaji,
  String tumu,
});

const _Kisayol _firmalar = (
  ad: 'Firmalar',
  adres: '/firmalar',
  simge: Icons.business_outlined,
);
const _Kisayol _kayitlar = (
  ad: 'İşlem kayıtları',
  adres: '/denetim/kayitlar',
  simge: Icons.history,
);

/// Rollerin ana sayfaları (docs/modules/dashboard.md). Yetkisi kapatılan kart ve kısayol görünmez (G22).
const _icerikler = <Rol, _Icerik>{
  Rol.kurum: (
    kartlar: [
      (
        baslik: 'Sonuç bekleyen ihale',
        alan: 'sonuc_bekleyen',
        adres: '/ihalelerim?sekme=kapali',
        yetki: Yetki.kazananSec,
      ),
      (
        baslik: 'Yanıtsız soru',
        alan: 'yanitsiz_soru',
        adres: '/ihalelerim?sekme=acik',
        yetki: Yetki.soruYanitla,
      ),
      (
        baslik: 'Açık ihale',
        alan: 'acik_ihale',
        adres: '/ihalelerim?sekme=acik',
        yetki: null,
      ),
      (
        baslik: 'Yakında açılacak ihale',
        alan: 'yakinda',
        adres: '/ihalelerim?sekme=yakinda',
        yetki: null,
      ),
    ],
    ilkiBekleyenIs: true,
    kisayollar: [
      (ad: 'İhale aç', adres: '/ihalelerim/yeni', simge: Icons.add),
      _firmalar,
    ],
    listeBasligi: 'Sonuç bekleyen ve açık ihaleleriniz',
    bosMesaji: 'Sonuç bekleyen veya açık ihaleniz yok.',
    tumu: '/ihalelerim',
  ),
  Rol.firma: (
    kartlar: [
      (
        baslik: 'Teklif verebileceğiniz ihale',
        alan: 'alanimda_acik',
        adres: '/ihaleler?durum=acik',
        yetki: Yetki.teklifVer,
      ),
      (
        baslik: 'Bekleyen teklif',
        alan: 'bekleyen_teklif',
        adres: '/tekliflerim?sekme=bekliyor',
        yetki: null,
      ),
      (
        baslik: 'Kazanan teklif',
        alan: 'kazanilan',
        adres: '/tekliflerim?sekme=kazandi',
        yetki: null,
      ),
      (
        baslik: 'Takip ettiğiniz, son 3 gün',
        alan: 'takip_son_3_gun',
        adres: '/takip',
        yetki: null,
      ),
    ],
    ilkiBekleyenIs: true,
    kisayollar: [
      (ad: 'Ürünlerim', adres: '/urunlerim', simge: Icons.inventory_2_outlined),
      (ad: 'Takip ettiklerim', adres: '/takip', simge: Icons.bookmark_border),
      _firmalar,
    ],
    listeBasligi: 'Alanınızdaki açık ihaleler',
    bosMesaji: 'Alanınızda açık ihale yok.',
    tumu: '/ihaleler?durum=acik',
  ),
  Rol.yonetici: (
    kartlar: [
      (
        baslik: 'Onay bekleyen hesap',
        alan: 'onay_bekleyen',
        adres: '/yonetim/kullanicilar?durum=beklemede',
        yetki: null,
      ),
      (
        baslik: 'Kurum',
        alan: 'kurum_sayisi',
        adres: '/yonetim/kullanicilar?durum=onayli&rol=kurum',
        yetki: null,
      ),
      (
        baslik: 'Firma',
        alan: 'firma_sayisi',
        adres: '/yonetim/kullanicilar?durum=onayli&rol=firma',
        yetki: null,
      ),
      (
        baslik: 'Açık ihale',
        alan: 'acik_ihale',
        adres: '/ihaleler?durum=acik',
        yetki: null,
      ),
    ],
    ilkiBekleyenIs: true,
    kisayollar: [
      (
        ad: 'Roller ve yetkiler',
        adres: '/yonetim/roller',
        simge: Icons.key_outlined,
      ),
      (
        ad: 'Kategoriler',
        adres: '/yonetim/kategoriler',
        simge: Icons.category_outlined,
      ),
      (ad: 'Raporlar', adres: '/raporlar', simge: Icons.bar_chart_outlined),
      _kayitlar,
    ],
    listeBasligi: 'Son açılan ihaleler',
    bosMesaji: 'Henüz ihale açılmadı.',
    tumu: '/ihaleler?durum=hepsi',
  ),
  Rol.denetci: (
    kartlar: [
      (
        baslik: 'Açık ihale',
        alan: 'acik_ihale',
        adres: '/ihaleler?durum=acik',
        yetki: null,
      ),
      (
        baslik: 'Son 30 günde kapanan ihale',
        alan: 'son_30_gunde_kapanan',
        adres: '/ihaleler?durum=kapali',
        yetki: null,
      ),
      (
        baslik: 'Sonuç bekleyen ihale',
        alan: 'sonuc_bekleyen',
        adres: '/ihaleler?durum=kapali',
        yetki: null,
      ),
      (
        baslik: 'Bugünkü işlem kaydı',
        alan: 'bugunku_kayit',
        adres: '/denetim/kayitlar',
        yetki: null,
      ),
    ],
    ilkiBekleyenIs: false,
    kisayollar: [_kayitlar, _firmalar],
    listeBasligi: 'Son kapanan ihaleler',
    bosMesaji: 'Henüz kapanan ihale yok.',
    tumu: '/ihaleler?durum=kapali',
  ),
};

/// E04
class AnaSayfaScreen extends ConsumerStatefulWidget {
  const AnaSayfaScreen({super.key});

  @override
  ConsumerState<AnaSayfaScreen> createState() => _AnaSayfaScreenState();
}

class _AnaSayfaScreenState extends ConsumerState<AnaSayfaScreen> {
  var _acilis = 0;

  /// Sekme ekranına geçilir, diğerleri ana sayfanın üstünde açılır.
  void _git(Rol rol, String adres) {
    final yol = Uri.parse(adres).path;
    if (sekmeler[rol]!.any((sekme) => sekme.adres == yol)) {
      // Numara her seferinde değişir, yoksa aynı karta ikinci dokunuşta süzgeç uygulanmazdı.
      context.go(adres, extra: ++_acilis);
    } else {
      context.push(adres);
    }
  }

  Future<void> _yenile(Rol rol) {
    ref
      ..invalidate(profilimProvider)
      ..invalidate(anaSayfaOzetiProvider);
    // Liste bunlardan hesaplanır.
    if (rol == Rol.kurum) ref.invalidate(ihalelerimProvider);
    if (rol == Rol.firma) ref.invalidate(urunlerimProvider);
    return ref.refresh(anaSayfaListesiProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final rol = ref.watch(rolumProvider);
    final icerik = _icerikler[rol];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ana Sayfa'),
        actions: const [BildirimZili()],
      ),
      // Çıkış yapılırken rol bir an boş kalır.
      body: rol == null || icerik == null ? null : _govde(rol, icerik),
    );
  }

  Widget _govde(Rol rol, _Icerik icerik) {
    final yetkiler = ref.watch(yetkilerProvider);
    bool acik(String adres) => adresAcikMi(Uri.parse(adres).path, yetkiler);

    final listeVar = yetkiler.contains(Yetki.ihaleOku);
    final liste = listeVar ? ref.watch(anaSayfaListesiProvider) : null;
    final kisayollar = [
      for (final kisayol in icerik.kisayollar)
        if (acik(kisayol.adres)) kisayol,
    ];

    return KartListesi(
      yenile: () => _yenile(rol),
      ust: [
        _Karsilama(rol),
        UcDurum(
          durum: ref.watch(anaSayfaOzetiProvider),
          yenile: () => ref.invalidate(anaSayfaOzetiProvider),
          icerik: (ozet) => SayiIzgarasi([
            for (final (sira, kart) in icerik.kartlar.indexed)
              if (acik(kart.adres) &&
                  (kart.yetki == null || yetkiler.contains(kart.yetki)))
                SayiKarti(
                  baslik: kart.baslik,
                  deger: sayiYaz(ozet[kart.alan]),
                  vurgulu:
                      sira == 0 && icerik.ilkiBekleyenIs && ozet[kart.alan] > 0,
                  dokununca: () => _git(rol, kart.adres),
                ),
          ]),
        ),
        if (kisayollar.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (:ad, :adres, :simge) in kisayollar)
                OutlinedButton.icon(
                  key: ValueKey(adres),
                  onPressed: () => context.push(adres),
                  icon: Icon(simge),
                  label: Text(ad),
                ),
            ],
          ),
        if (liste != null) ...[
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    icerik.listeBasligi,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              if (acik(icerik.tumu))
                TextButton(
                  onPressed: () => _git(rol, icerik.tumu),
                  child: const Text('Tümünü gör'),
                ),
            ],
          ),
          UcDurum(
            durum: liste,
            yenile: () => ref.invalidate(anaSayfaListesiProvider),
            bosMu: (liste) => liste.ihaleler.isEmpty,
            bosDurum: liste.value?.urunGerekli ?? false
                ? BosDurum(
                    mesaj: 'Alanınızdaki ihaleleri görmek için ürün ekleyin.',
                    simge: Icons.inventory_2_outlined,
                    dugme: acik('/urunlerim/yeni')
                        ? OutlinedButton(
                            onPressed: () => context.push('/urunlerim/yeni'),
                            child: const Text('Ürün ekle'),
                          )
                        : null,
                  )
                : BosDurum(mesaj: icerik.bosMesaji),
            // Kartlar aşağıda, yalnızca ekrana girince çizilir.
            icerik: (_) => const SizedBox.shrink(),
          ),
        ],
      ],
      gruplar: [
        (
          baslik: null,
          kartlar: [
            if (liste?.gosterilen case final liste?)
              for (final kayit in liste.ihaleler)
                IhaleKarti(
                  kayit.ihale,
                  uyari: rol == Rol.kurum && kayit.sonucBekliyor
                      ? 'Sonuç bekliyor'
                      : null,
                ),
          ],
        ),
      ],
    );
  }
}

/// Kullanıcının ve kuruluşunun adı. Okunamazsa sayfanın kalanı yine çalışır.
class _Karsilama extends ConsumerWidget {
  const _Karsilama(this.rol);

  final Rol rol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kendim = ref.watch(profilimProvider).value;
    if (kendim == null) return const SizedBox.shrink();
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(kendim.profil.adSoyad, style: tema.textTheme.titleLarge),
        Text(
          kendim.kurum?.ad ?? kendim.firma?.ad ?? rol.ad,
          style: tema.textTheme.bodyMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
