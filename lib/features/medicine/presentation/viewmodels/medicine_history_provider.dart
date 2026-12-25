import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../history/presentation/history_provider.dart';
import '../../domain/models/medicine_history.dart';

final medicineHistoryProvider = FutureProvider.autoDispose
    .family<MedicineHistory, String>((ref, medicineId) async {
  final profile = ref.watch(activeProfileIdProvider);
  final logs = await ref.watch(historyRepositoryProvider).getDoseLogs(
        profile,
        DateTime(1970),
        DateTime(9999, 12, 31),
      );
  return MedicineHistory(logs, medicineId);
});
