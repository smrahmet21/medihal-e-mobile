import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/sehir.dart';
import '../repositories/katalog_repository.dart';

final sehirlerProvider = FutureProvider<List<Sehir>>(
  (ref) => ref.watch(katalogRepositoryProvider).sehirler(),
);
