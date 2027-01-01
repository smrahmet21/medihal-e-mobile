import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/hatalar.dart';
import '../../models/rol.dart';
import '../../models/yetki.dart';
import '../../providers/yonetim_provider.dart';
import '../../widgets/bolum_karti.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/uc_durum.dart';

/// E27
class RollerScreen extends ConsumerStatefulWidget {
  const RollerScreen({super.key});

  @override
  ConsumerState<RollerScreen> createState() => _RollerScreenState();
}

class _RollerScreenState extends ConsumerState<RollerScreen> {
  Rol _rol = Rol.yonetici;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Roller ve Yetkiler')),
      body: UcDurum(
        durum: ref.watch(rollerProvider),
        yenile: () => ref.invalidate(rollerProvider),
        icerik: (veri) => KartListesi(
          yenile: () => ref.refresh(rollerProvider.future),
          ust: [
            Wrap(
              spacing: 8,
              children: [
                for (final rol in Rol.values)
                  ChoiceChip(
                    label: Text(rol.ad),
                    selected: rol == _rol,
                    onSelected: (_) => setState(() => _rol = rol),
                  ),
              ],
            ),
            // Anahtarlı satırın yüksekliği önceden bilinemez, kartlar yan yana dizilmez.
            for (final MapEntry(key: modul, value: yetkiler) in moduleGore(
              veri.yetkiler,
              _rol,
            ).entries)
              BolumKarti(
                baslik: modul,
                child: Column(
                  children: [
                    for (final yetki in yetkiler)
                      _YetkiDugmesi(
                        // Rol değişince düğme baştan kurulur, süren kaydın durumu taşınmaz.
                        key: ValueKey((_rol, yetki.kod)),
                        rol: _rol,
                        yetki: yetki,
                        acik: veri.rolYetkileri[_rol]!.contains(yetki.kod),
                      ),
                  ],
                ),
              ),
          ],
          gruplar: const [],
        ),
      ),
    );
  }
}

class _YetkiDugmesi extends ConsumerStatefulWidget {
  const _YetkiDugmesi({
    required this.rol,
    required this.yetki,
    required this.acik,
    super.key,
  });

  final Rol rol;
  final YetkiTanimi yetki;
  final bool acik;

  @override
  ConsumerState<_YetkiDugmesi> createState() => _YetkiDugmesiState();
}

class _YetkiDugmesiState extends ConsumerState<_YetkiDugmesi> {
  var _kaydediliyor = false;

  Future<void> _degistir(bool acik) async {
    final YetkiTanimi(:kod, :ad) = widget.yetki;
    if (!acik) {
      final rol = widget.rol.ad;
      final onay = await OnayPenceresi(
        baslik: 'Yetki kaldırılsın mı?',
        mesaj:
            "$rol rolünden '$ad' yetkisi kaldırılsın mı? "
            'Bütün ${turkceKucult(rol)} hesapları etkilenir.',
        onayMetni: 'Kaldır',
      ).sor(context);
      if (!onay || !mounted) return;
    }
    final mesajlar = ScaffoldMessenger.of(context);
    setState(() => _kaydediliyor = true);
    try {
      await ref
          .read(rollerProvider.notifier)
          .yetkiDegistir(widget.rol, kod, acik: acik);
    } on UygulamaHatasi catch (hata) {
      mesajlar.showSnackBar(
        SnackBar(content: Text('Yetki değiştirilemedi. ${hata.mesaj}')),
      );
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kilitli = kilitliMi(widget.rol, widget.yetki.kod);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: widget.acik,
      onChanged: kilitli || _kaydediliyor ? null : _degistir,
      title: Text(widget.yetki.ad),
      subtitle: kilitli ? const Text('Kaldırılırsa kimse geri veremez.') : null,
    );
  }
}
