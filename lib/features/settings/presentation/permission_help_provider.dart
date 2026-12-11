import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/permission_help_service.dart';
import '../domain/models/permission_help_state.dart';

final permissionHelpServiceProvider = Provider<PermissionHelpService>(
  (ref) => PlatformPermissionHelpService(),
);

final permissionHelpViewModelProvider =
    StateNotifierProvider<PermissionHelpViewModel, PermissionHelpState>(
  (ref) => PermissionHelpViewModel(ref.watch(permissionHelpServiceProvider)),
);

class PermissionHelpViewModel extends StateNotifier<PermissionHelpState> {
  PermissionHelpViewModel(this._service) : super(const PermissionHelpState());

  final PermissionHelpService _service;

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    try {
      final Map<String, bool?> statuses = await _service.getStatuses();
      state = state.copyWith(
        notifications: _toStatus(statuses['notifications']),
        exactAlarms: _toStatus(statuses['exactAlarms']),
        battery: _toStatus(statuses['battery']),
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(
        notifications: PermissionHelpStatus.cannotCheck,
        exactAlarms: PermissionHelpStatus.cannotCheck,
        battery: PermissionHelpStatus.cannotCheck,
        isLoading: false,
      );
    }
  }

  Future<void> openSettings(PermissionHelpStep step) async {
    state = state.copyWith(clearManualStep: true);
    try {
      final bool opened = await _service.openSettings(_kindFor(step));
      if (!opened) state = state.copyWith(manualStep: step);
    } catch (_) {
      state = state.copyWith(manualStep: step);
    }
  }

  static PermissionHelpStatus _toStatus(bool? allowed) => switch (allowed) {
        true => PermissionHelpStatus.allowed,
        false => PermissionHelpStatus.notAllowed,
        null => PermissionHelpStatus.cannotCheck,
      };

  static String _kindFor(PermissionHelpStep step) => switch (step) {
        PermissionHelpStep.notifications => 'notifications',
        PermissionHelpStep.exactAlarms => 'exactAlarms',
        PermissionHelpStep.battery => 'battery',
      };
}
