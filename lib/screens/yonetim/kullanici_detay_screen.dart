import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bicim.dart';
import '../../core/dogrulama.dart';
import '../../core/hatalar.dart';
import '../../core/yetkiler.dart';
import '../../models/hesap_durumu.dart';
import '../../models/kullanici.dart';
import '../../models/rol.dart';
import '../../providers/oturum_provider.dart';
import '../../providers/yonetim_provider.dart';
import '../../widgets/alt_islemler.dart';
import '../../widgets/bilgi_satiri.dart';
import '../../widgets/bolum_karti.dart';
import '../../widgets/etiketler.dart';
import '../../widgets/kart_listesi.dart';
import '../../widgets/neden_penceresi.dart';
import '../../widgets/onay_penceresi.dart';
import '../../widgets/tehlikeli_dugme.dart';
import '../../widgets/uc_durum.dart';

/// E26
class KullaniciDetayScreen extends ConsumerStatefulWidget {
  const KullaniciDetayScreen({required this.kullaniciId, super.key});

  final String kullaniciId;

  @override
  ConsumerState<KullaniciDetayScreen> createState() =>
      _KullaniciDetayScreenState();
}

class _KullaniciDetayScreenState extends ConsumerState<KullaniciDetayScreen> {
  var _suruyor = false;

  KullaniciNotifier get _islemler =>
      ref.read(kullaniciProvider(widget.kullaniciId).notifier);

  Future<void> _calistir(Future<void> Function() islem, String mesaj) async {
    setState(() => _suruyor = true);
    try {
      await islem();
      if (mounted) _bildir(mesaj);
    } on UygulamaHatasi catch (hata) {
      if (mounted) _bildir(hata.mesaj);
    } finally {
      if (mounted) setState(() => _suruyor = false);
    }
  }

  void _bildir(String mesaj) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mesaj)));

  Future<void> _onayla(Kullanici kullanici) async {
    final onay = await OnayPenceresi(
      baslik: 'Hesap onaylansın mı?',
      mesaj: [
        kullanici.gorunenAd,
        if (kullanici.vergiNo case final vergiNo?) 'Vergi numarası: $vergiNo',
        '',
        switch (kullanici.rol) {
          Rol.kurum => 'Onaylanan kurum ihale açabilir.',
          Rol.firma => 'Onaylanan firma ihalelere teklif verebilir.',
          _ => 'Onaylanan denetçi kapanmış ihalelerin tekliflerini görebilir.',
        },
      ].join('\n'),
      onayMetni: 'Onayla',
    ).sor(context);
    if (!onay || !mounted) return;
    await _calistir(
      () => _islemler.durumDegistir(HesapDurumu.onayli),
      'Hesap onaylandı.',
    );
  }

  /// Reddedilen hesap da askıda durumuna geçer (G20).
  Future<void> _askiyaAl({required bool ret}) async {
    final bitti = await NedenPenceresi(
      baslik: ret ? 'Hesap reddedilsin mi?' : 'Hesap askıya alınsın mı?',
      mesaj: ret
          ? 'Hesap askıya alınır. Sahibi uygulamaya girince bu nedeni okur.'
          : 'Kullanıcı ihaleleri göremez ve işlem yapamaz. Verilmiş teklifleri silinmez.',
      etiket: 'Neden',
      yardim: '5-300 karakter. Hesabın sahibi okur.',
      kontrol: Dogrulama.askiNedeni,
      onayMetni: ret ? 'Reddet' : 'Askıya al',
      gonder: (neden) =>
          _islemler.durumDegistir(HesapDurumu.askida, neden: neden),
    ).sor(context);
    if (bitti && mounted) {
      _bildir(ret ? 'Hesap reddedildi.' : 'Hesap askıya alındı.');
    }
  }

  Future<void> _rolDegistir(Kullanici kullanici) async {
    final ata = kullanici.rol == Rol.denetci;
    final onay = await OnayPenceresi(
      baslik: ata ? 'Yönetici yapılsın mı?' : 'Yöneticilikten çıkarılsın mı?',
      mesaj: ata
          ? '${kullanici.adSoyad} bütün hesapları, rolleri ve kategorileri yönetebilir.'
          : '${kullanici.adSoyad} denetçi olur, hesapları ve rolleri artık yönetemez.',
      onayMetni: ata ? 'Yönetici yap' : 'Yöneticilikten çıkar',
    ).sor(context);
    if (!onay || !mounted) return;
    await _calistir(
      () => _islemler.rolDegistir(ata ? Rol.yonetici : Rol.denetci),
      ata ? 'Hesap yönetici yapıldı.' : 'Hesap denetçi yapıldı.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final saglayici = kullaniciProvider(widget.kullaniciId);
    final durum = ref.watch(saglayici);
    final kendisi = ref.watch(kullaniciKimligiProvider) == widget.kullaniciId;
    final rolVerebilir =
        !kendisi && ref.watch(yetkilerProvider).contains(Yetki.rolYonet);

    return Scaffold(
      appBar: AppBar(title: const Text('Kullanıcı Detayı')),
      bottomNavigationBar: switch (durum.gosterilen) {
        null => null,
        _ when kendisi => const AltIslemler(
          mesaj: 'Kendi hesabınızı değiştiremezsiniz.', // G21
          dugmeler: [],
        ),
        final kullanici => AltIslemler(dugmeler: _durumDugmeleri(kullanici)),
      },
      body: UcDurum(
        durum: durum,
        yenile: () => ref.invalidate(saglayici),
        icerik: (kullanici) => KartListesi(
          yenile: () => ref.refresh(saglayici.future),
          ust: [
            _Bilgiler(kullanici),
            if (rolVerebilir) ?_yoneticiAtamasi(kullanici),
          ],
          gruplar: const [],
        ),
      ),
    );
  }

  List<Widget> _durumDugmeleri(Kullanici kullanici) =>
      switch (kullanici.durum) {
        HesapDurumu.beklemede => [
          FilledButton(
            key: const ValueKey('hesabiOnayla'),
            onPressed: _suruyor ? null : () => _onayla(kullanici),
            child: const Text('Onayla'),
          ),
          TehlikeliDugme(
            onPressed: _suruyor ? null : () => _askiyaAl(ret: true),
            child: const Text('Reddet'),
          ),
        ],
        HesapDurumu.onayli => [
          TehlikeliDugme(
            key: const ValueKey('askiyaAl'),
            onPressed: _suruyor ? null : () => _askiyaAl(ret: false),
            child: const Text('Askıya al'),
          ),
        ],
        HesapDurumu.askida => [
          FilledButton(
            onPressed: _suruyor
                ? null
                : () => _calistir(
                    () => _islemler.durumDegistir(HesapDurumu.onayli),
                    'Hesap askıdan çıkarıldı.',
                  ),
            child: const Text('Askıdan çıkar'),
          ),
        ],
      };

  /// Kurum ve firma hesabının rolü değişmez (G21).
  Widget? _yoneticiAtamasi(Kullanici kullanici) {
    final metin = switch (kullanici.rol) {
      Rol.denetci => (
        'Bu hesap denetçi. Yönetici yapılırsa hesapları ve rolleri yönetebilir.',
        'Yönetici yap',
      ),
      Rol.yonetici => (
        'Bu hesap yönetici. Çıkarılırsa denetçi olur.',
        'Yöneticilikten çıkar',
      ),
      _ => null,
    };
    if (metin == null) return null;
    return BolumKarti(
      baslik: 'Yöneticilik',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(metin.$1),
          OutlinedButton(
            onPressed: _suruyor ? null : () => _rolDegistir(kullanici),
            child: Text(metin.$2),
          ),
        ],
      ),
    );
  }
}

class _Bilgiler extends StatelessWidget {
  const _Bilgiler(this.kullanici);

  final Kullanici kullanici;

  @override
  Widget build(BuildContext context) {
    final kurulusVar = kullanici.kurulusAdi != null;
    return BolumKarti(
      baslik: kullanici.gorunenAd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HesapEtiketi(kullanici.durum),
              BilgiEtiketi(kullanici.rol.ad),
            ],
          ),
          const Divider(height: 24),
          if (kullanici.durumNotu case final neden?)
            BilgiSatiri(etiket: 'Askı nedeni', deger: neden),
          if (kullanici.vergiNo case final vergiNo?)
            BilgiSatiri(etiket: 'Vergi numarası', deger: vergiNo),
          if (kullanici.sehirAdi case final sehir?)
            BilgiSatiri(etiket: 'Şehir', deger: sehir),
          BilgiSatiri(
            etiket: kurulusVar ? 'Yetkili kişi' : 'Ad soyad',
            deger: kullanici.adSoyad,
          ),
          BilgiSatiri(etiket: 'E-posta', deger: kullanici.eposta),
          BilgiSatiri(
            etiket: 'Telefon',
            deger: kullanici.telefon ?? 'Eklenmedi',
          ),
          BilgiSatiri(
            etiket: 'Kayıt tarihi',
            deger: tarihYaz(kullanici.olusturuldu),
          ),
        ],
      ),
    );
  }
}
