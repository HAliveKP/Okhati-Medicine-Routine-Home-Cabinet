import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../domain/models/cabinet_filter.dart';
import '../../domain/models/medicine.dart';
import '../../domain/models/medicine_status.dart';
import '../../domain/repositories/medicine_repository.dart';

/// UI state for the Cabinet list.
class CabinetState {
  const CabinetState({
    this.isLoading = true,
    this.hasError = false,
    this.isSearching = false,
    this.query = '',
    this.filter = CabinetFilter.all,
    this.conditionFilter,
    this.medicines = const <Medicine>[],
  });

  final bool isLoading;
  final bool hasError;
  final bool isSearching;
  final String query;
  final CabinetFilter filter;
  final String? conditionFilter;
  final List<Medicine> medicines;

  List<String> get conditions => medicines
      .expand((Medicine medicine) => medicine.allConditionTags)
      .map((String tag) => tag.trim())
      .where((String tag) => tag.isNotEmpty)
      .toSet()
      .toList(growable: false)
    ..sort((String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()));

  /// Medicines after applying the status filter and the search query.
  List<Medicine> get visibleMedicines {
    final String needle = query.trim().toLowerCase();
    return medicines.where((Medicine medicine) {
      final bool matchesFilter = switch (filter) {
        CabinetFilter.all => true,
        CabinetFilter.problems => medicine.status == MedicineStatus.lowStock ||
            medicine.status == MedicineStatus.expiring ||
            medicine.status == MedicineStatus.expired,
        CabinetFilter.low => medicine.status == MedicineStatus.lowStock,
        CabinetFilter.expiring => medicine.status == MedicineStatus.expiring,
        CabinetFilter.expired => medicine.status == MedicineStatus.expired,
        CabinetFilter.good => medicine.status == MedicineStatus.good,
        CabinetFilter.due => medicine.status == MedicineStatus.due,
        CabinetFilter.taken => medicine.status == MedicineStatus.taken,
        CabinetFilter.missed => medicine.status == MedicineStatus.missed,
        CabinetFilter.completed => medicine.status == MedicineStatus.completed,
      };
      if (!matchesFilter) return false;
      if (conditionFilter != null &&
          !medicine.allConditionTags.any(
            (String tag) =>
                tag.trim().toLowerCase() ==
                conditionFilter!.trim().toLowerCase(),
          )) {
        return false;
      }
      if (needle.isEmpty) return true;
      return medicine.name.toLowerCase().contains(needle) ||
          medicine.allConditionTags.any(
            (tag) => tag.toLowerCase().contains(needle),
          );
    }).toList(growable: false);
  }

  CabinetState copyWith({
    bool? isLoading,
    bool? hasError,
    bool? isSearching,
    String? query,
    CabinetFilter? filter,
    String? conditionFilter,
    bool clearConditionFilter = false,
    List<Medicine>? medicines,
  }) {
    return CabinetState(
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
      isSearching: isSearching ?? this.isSearching,
      query: query ?? this.query,
      filter: filter ?? this.filter,
      conditionFilter:
          clearConditionFilter ? null : conditionFilter ?? this.conditionFilter,
      medicines: medicines ?? this.medicines,
    );
  }
}

/// Holds Cabinet state and actions. Never imports widgets.
class CabinetViewModel extends StateNotifier<CabinetState> {
  CabinetViewModel({required this.repository}) : super(const CabinetState());

  final MedicineRepository repository;
  StreamSubscription<List<Medicine>>? _medicinesSubscription;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, hasError: false);
    try {
      final List<Medicine> medicines = await repository.listMedicines();
      state = state.copyWith(isLoading: false, medicines: medicines);
      await _medicinesSubscription?.cancel();
      _medicinesSubscription = repository.watchMedicines().listen(
            (updated) => state = state.copyWith(
              isLoading: false,
              hasError: false,
              medicines: updated,
            ),
            onError: (_) =>
                state = state.copyWith(isLoading: false, hasError: true),
          );
    } catch (_) {
      state = state.copyWith(isLoading: false, hasError: true);
    }
  }

  void setFilter(CabinetFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void setConditionFilter(String? condition) {
    state = state.copyWith(
      conditionFilter: condition,
      clearConditionFilter: condition == null,
    );
  }

  void setQuery(String query) {
    state = state.copyWith(query: query);
  }

  void toggleSearch() {
    state = state.copyWith(isSearching: !state.isSearching, query: '');
  }

  void closeSearch() {
    state = state.copyWith(isSearching: false, query: '');
  }

  @override
  void dispose() {
    _medicinesSubscription?.cancel();
    super.dispose();
  }
}

final cabinetViewModelProvider =
    StateNotifierProvider<CabinetViewModel, CabinetState>((ref) {
  final CabinetViewModel viewModel = CabinetViewModel(
    repository: ref.watch(medicineRepositoryProvider),
  );
  viewModel.load();
  return viewModel;
});
