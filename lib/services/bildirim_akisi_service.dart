import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

final bildirimAkisiServiceProvider = Provider<BildirimAkisiService>(
  (ref) => BildirimAkisiService(ref.watch(supabaseProvider)),
);

/// Supabase Realtime. Kopan bağlantıyı supabase_flutter kendisi yeniden kurar.
class BildirimAkisiService {
  const BildirimAkisiService(this._supabase);

  final SupabaseClient _supabase;

  /// [tablo] içine, [sutun] değeri [deger] olarak eklenen satırlar.
  ///
  /// Dinleme her hazır olduğunda `null` gelir: o ana kadar eklenen satırlar akıştan gelmez,
  /// listeyi yeniden okumak gerekir. Dinleyici ayrılınca kanal kapanır.
  Stream<Map<String, dynamic>?> eklenenler({
    required String tablo,
    required String sutun,
    required String deger,
  }) {
    late final StreamController<Map<String, dynamic>?> olaylar;
    RealtimeChannel? kanal;

    void yay(Map<String, dynamic>? satir) {
      if (!olaylar.isClosed) olaylar.add(satir);
    }

    olaylar = StreamController(
      onListen: () => kanal = _supabase
          .channel('$tablo:$deger')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: tablo,
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: sutun,
              value: deger,
            ),
            callback: (olay) => yay(olay.newRecord),
          )
          // `subscribe` sonucu kullanılmaz: kanal açıldıktan sonra tablo dinlemesi birkaç saniye
          // daha hazırlanır ve aradaki satırlar gelmez. Hazır olduğunu bu olay bildirir.
          .onSystemEvents((olay) {
            if (olay is Map && olay['status'] == 'ok') yay(null);
          })
          .subscribe(),
      onCancel: () async {
        if (kanal case final kanal?) await _supabase.removeChannel(kanal);
        await olaylar.close();
      },
    );
    return olaylar.stream;
  }
}
