import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/features/settings/data/permission_help_service.dart';
import 'package:okhati/features/settings/domain/models/permission_help_state.dart';
import 'package:okhati/features/settings/presentation/permission_help_provider.dart';

class _FakePermissionHelpService implements PermissionHelpService {
  Map<String, bool?> statuses = <String, bool?>{
    'notifications': true,
    'exactAlarms': false,
    'battery': null,
  };
  bool settingsOpened = false;
  Object? statusError;
  Object? openError;
  String? openedKind;

  @override
  Future<Map<String, bool?>> getStatuses() async {
    if (statusError case final Object error) throw error;
    return statuses;
  }

  @override
  Future<bool> openSettings(String kind) async {
    if (openError case final Object error) throw error;
    openedKind = kind;
    return settingsOpened;
  }
}

void main() {
  test('US58 refresh maps phone permission results to clear statuses',
      () async {
    final _FakePermissionHelpService service = _FakePermissionHelpService();
    final PermissionHelpViewModel viewModel = PermissionHelpViewModel(service);

    await viewModel.refresh();

    expect(viewModel.state.notifications, PermissionHelpStatus.allowed);
    expect(viewModel.state.exactAlarms, PermissionHelpStatus.notAllowed);
    expect(viewModel.state.battery, PermissionHelpStatus.cannotCheck);
    expect(viewModel.state.isLoading, isFalse);
  });

  test("US58 shows a can't check state if the phone status call fails",
      () async {
    final _FakePermissionHelpService service = _FakePermissionHelpService()
      ..statusError = Exception('unavailable');
    final PermissionHelpViewModel viewModel = PermissionHelpViewModel(service);

    await viewModel.refresh();

    expect(viewModel.state.notifications, PermissionHelpStatus.cannotCheck);
    expect(viewModel.state.exactAlarms, PermissionHelpStatus.cannotCheck);
    expect(viewModel.state.battery, PermissionHelpStatus.cannotCheck);
  });

  test('US58 failed settings link gives the matching manual step', () async {
    final _FakePermissionHelpService service = _FakePermissionHelpService();
    final PermissionHelpViewModel viewModel = PermissionHelpViewModel(service);

    await viewModel.openSettings(PermissionHelpStep.battery);

    expect(service.openedKind, 'battery');
    expect(viewModel.state.manualStep, PermissionHelpStep.battery);
  });
}
