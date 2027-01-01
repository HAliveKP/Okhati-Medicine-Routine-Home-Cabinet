import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../family/presentation/active_profile_provider.dart';
import '../viewmodels/today_view_model.dart';
import '../widgets/today_dashboard.dart';

/// Today dashboard. State and actions live in [TodayViewModel].
///
/// Implements [WidgetsBindingObserver] so that missed-dose check runs:
/// - on initial load, and
/// - whenever the app returns to the foreground (AppLifecycleState.resumed).
class TodayView extends ConsumerStatefulWidget {
  const TodayView({super.key});

  @override
  ConsumerState<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends ConsumerState<TodayView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Run missed-dose check after the first frame, once Firebase is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(todayViewModelProvider.notifier).checkMissedDoses();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed) {
      ref.read(todayViewModelProvider.notifier).checkMissedDoses();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(todayViewModelProvider).copyWith(
          profileName: ref.watch(activeProfileProvider)?.name ??
              ref.watch(profileNameProvider),
        );
    return TodayDashboard(
      state: state,
      viewModel: ref.read(todayViewModelProvider.notifier),
      settings: ref.read(appSettingsControllerProvider),
    );
  }
}
