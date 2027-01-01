import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/yetkiler.dart';
import '../../models/islem_kaydi.dart';
import '../../providers/oturum_provider.dart';
import '../../providers/rapor_provider.dart';
import '../../widgets/bos_durum.dart';
import '../../widgets/devam_gostergesi.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/suzgec_alani.dart';
import '../../widgets/uc_durum.dart';

/// E29. Açık ihalenin teklif kayıtları veritabanından hiç gelmez (G26). Ekran bunu söylemez,
/// söyleseydi teklif verildiği anlaşılırdı.
class KayitlarScreen extends ConsumerStatefulWidget {
  const KayitlarScreen({super.key});

  @override
  ConsumerState<KayitlarScreen> createState() => _KayitlarScreenState();
}

class _KayitlarScreenState extends ConsumerState<KayitlarScreen> {
  KayitSuzgeci _suzgec = bosKayitSuzgeci;

  void _temizle() => setState(() => _suzgec = bosKayitSuzgeci);

  @override
  Widget build(BuildContext context) {
    final saglayici = kayitlarProvider(_suzgec);
    final durum = ref.watch(saglayici);
    final liste = durum.gosterilen;
    final ihaleAcabilir = ref.watch(yetkilerProvider).contains(Yetki.ihaleOku);
    return Scaffold(
      appBar: AppBar(title: const Text('İşlem Kayıtları')),
      body: KartListesi(
        yenile: () => ref.refresh(saglayici.future),
        ust: [
          SuzgecAlani(
            etiket: 'İşlem türü',
            secenekler: islemAdlari,
            secili: _suzgec.islem,
            secildi: (islem) => setState(
              () => _suzgec = (
                islem: islem,
                ilkGun: _suzgec.ilkGun,
                sonGun: _suzgec.sonGun,
              ),
            ),
          ),
          _TarihAraligi(
            suzgec: _suzgec,
            secildi: (aralik) => setState(
              () => _suzgec = (
                islem: _suzgec.islem,
                ilkGun: aralik.start,
                sonGun: aralik.end,
              ),
            ),
          ),
          if (_suzgec != bosKayitSuzgeci)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _temizle,
                child: const Text('Süzgeçleri temizle'),
              ),
            ),
          UcDurum(
            durum: durum,
            yenile: () => ref.invalidate(saglayici),
            bosMu: (liste) => liste.kayitlar.isEmpty,
            bosDurum: BosDurum(
              mesaj: _suzgec == bosKayitSuzgeci
                  ? 'Henüz işlem kaydı yok.'
                  : 'Bu süzgeçlere uyan kayıt yok.',
              simge: Icons.history,
            ),
            // Kartlar aşağıda, yalnızca ekrana girince çizilir.
            icerik: (_) => const SizedBox.shrink(),
          ),
        ],
        gruplar: [
          for (final (:gun, :kayitlar) in guneGore(liste?.kayitlar ?? const []))
            (
              baslik: Semantics(
                header: true,
                child: Text(
                  tarihYaz(gun),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              kartlar: [
                for (final kayit in kayitlar)
                  _KayitKarti(
                    kayit,
                    ac: switch (kayit.ihaleId) {
                      final id? when ihaleAcabilir => () => context.push(
                        '/ihaleler/$id',
                      ),
                      _ => null,
                    },
                  ),
              ],
            ),
        ],
        alt: [
          if (liste != null && liste.devamiVar)
            DevamGostergesi(
              key: ValueKey((_suzgec, liste.kayitlar.length)),
              hata: liste.devamHatasi,
              yukle: () => ref.read(saglayici.notifier).devaminiYukle(),
            ),
        ],
      ),
    );
  }
}

class _TarihAraligi extends StatelessWidget {
  const _TarihAraligi({required this.suzgec, required this.secildi});

  final KayitSuzgeci suzgec;
  final ValueChanged<DateTimeRange> secildi;

  Future<void> _sec(BuildContext context) async {
    final (islem: _, :ilkGun, :sonGun) = suzgec;
    final aralik = await showDateRangePicker(
      context: context,
      helpText: 'Tarih aralığı',
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(DateTime.now()),
      initialDateRange: ilkGun == null || sonGun == null
          ? null
          : DateTimeRange(start: ilkGun, end: sonGun),
    );
    if (aralik != null) secildi(aralik);
  }

  @override
  Widget build(BuildContext context) {
    final (islem: _, :ilkGun, :sonGun) = suzgec;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => _sec(context),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Tarih aralığı',
              suffixIcon: Icon(Icons.calendar_today_outlined),
            ),
            child: Text(
              ilkGun == null || sonGun == null
                  ? 'Hepsi'
                  : '${tarihYaz(ilkGun)} - ${tarihYaz(sonGun)}',
            ),
          ),
        ),
      ),
    );
  }
}

class _KayitKarti extends StatelessWidget {
  const _KayitKarti(this.kayit, {required this.ac});

  final IslemKaydi kayit;

  /// Kaydın ihalesi yoksa veya silindiyse `null`.
  final VoidCallback? ac;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: ac,
      title: Text(kayit.islemAdi),
      subtitle: Text(
        '${kayit.aciklama}\n${saatYaz(kayit.zaman)}, ${kayit.yapanAdi}',
      ),
      trailing: ac == null ? null : const Icon(Icons.chevron_right),
    ),
  );
}
