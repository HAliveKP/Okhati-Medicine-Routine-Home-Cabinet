import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import 'medicine_entry_view_model.dart';

final medicineEntryViewModelProvider =
    StateNotifierProvider<MedicineEntryViewModel, MedicineEntryState>(
  (ref) => MedicineEntryViewModel(
    ref.watch(medicineRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
