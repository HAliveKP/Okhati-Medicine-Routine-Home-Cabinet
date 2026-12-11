import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../domain/models/permission_help_state.dart';
import '../permission_help_provider.dart';

class PermissionHelpView extends ConsumerStatefulWidget {
  const PermissionHelpView({super.key});

  @override
  ConsumerState<PermissionHelpView> createState() => _PermissionHelpViewState();
}

class _PermissionHelpViewState extends ConsumerState<PermissionHelpView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(permissionHelpViewModelProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(permissionHelpViewModelProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PermissionHelpState state =
        ref.watch(permissionHelpViewModelProvider);
    final PermissionHelpViewModel viewModel = ref.read(
      permissionHelpViewModelProvider.notifier,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: AppTopBar(
                title: l10n.permissionHelpTitle,
                backLabel: l10n.commonBack,
                onBack: () => context.go(AppRoutes.settings),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.pageInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.permissionHelpIntro,
                        style: AppTypography.title.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: AppSpacing.l),
                      _PermissionStepCard(
                        title: l10n.permissionHelpNotificationsTitle,
                        explanation: l10n.permissionHelpNotificationsBody,
                        status:
                            state.statusFor(PermissionHelpStep.notifications),
                        isLoading: state.isLoading,
                        showManualSteps: state.manualStep ==
                            PermissionHelpStep.notifications,
                        manualSteps: l10n.permissionHelpManualNotifications,
                        labels: _PermissionHelpLabels.from(l10n),
                        onOpen: () => viewModel.openSettings(
                          PermissionHelpStep.notifications,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m),
                      _PermissionStepCard(
                        title: l10n.permissionHelpExactTitle,
                        explanation: l10n.permissionHelpExactBody,
                        status: state.statusFor(PermissionHelpStep.exactAlarms),
                        isLoading: state.isLoading,
                        showManualSteps:
                            state.manualStep == PermissionHelpStep.exactAlarms,
                        manualSteps: l10n.permissionHelpManualExact,
                        labels: _PermissionHelpLabels.from(l10n),
                        onOpen: () => viewModel.openSettings(
                          PermissionHelpStep.exactAlarms,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m),
                      _PermissionStepCard(
                        title: l10n.permissionHelpBatteryTitle,
                        explanation: l10n.permissionHelpBatteryBody,
                        status: state.statusFor(PermissionHelpStep.battery),
                        isLoading: state.isLoading,
                        showManualSteps:
                            state.manualStep == PermissionHelpStep.battery,
                        manualSteps: l10n.permissionHelpManualBattery,
                        labels: _PermissionHelpLabels.from(l10n),
                        onOpen: () => viewModel.openSettings(
                          PermissionHelpStep.battery,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.l),
                      _TipCard(text: l10n.permissionHelpSamsung),
                      const SizedBox(height: AppSpacing.s),
                      _TipCard(text: l10n.permissionHelpXiaomi),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionHelpLabels {
  const _PermissionHelpLabels({
    required this.allowed,
    required this.notAllowed,
    required this.cannotCheck,
    required this.checking,
    required this.openSettings,
    required this.manualTitle,
  });

  final String allowed;
  final String notAllowed;
  final String cannotCheck;
  final String checking;
  final String openSettings;
  final String manualTitle;

  factory _PermissionHelpLabels.from(AppLocalizations l10n) =>
      _PermissionHelpLabels(
        allowed: l10n.permissionHelpAllowed,
        notAllowed: l10n.permissionHelpNotAllowed,
        cannotCheck: l10n.permissionHelpCannotCheck,
        checking: l10n.permissionHelpChecking,
        openSettings: l10n.permissionHelpOpenSettings,
        manualTitle: l10n.permissionHelpManualTitle,
      );
}

class _PermissionStepCard extends StatelessWidget {
  const _PermissionStepCard({
    required this.title,
    required this.explanation,
    required this.status,
    required this.isLoading,
    required this.showManualSteps,
    required this.manualSteps,
    required this.labels,
    required this.onOpen,
  });

  final String title;
  final String explanation;
  final PermissionHelpStatus status;
  final bool isLoading;
  final bool showManualSteps;
  final String manualSteps;
  final _PermissionHelpLabels labels;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final String statusText = isLoading
        ? labels.checking
        : switch (status) {
            PermissionHelpStatus.allowed => labels.allowed,
            PermissionHelpStatus.notAllowed => labels.notAllowed,
            PermissionHelpStatus.cannotCheck => labels.cannotCheck,
          };
    final Color statusColor = status == PermissionHelpStatus.allowed
        ? AppColors.primary
        : AppColors.textPrimary;

    return Card(
      color: AppColors.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppTypography.heading.copyWith(fontSize: 20)),
            const SizedBox(height: AppSpacing.s),
            Text(explanation, style: AppTypography.body.copyWith(fontSize: 17)),
            const SizedBox(height: AppSpacing.m),
            Semantics(
              label: statusText,
              child: Text(
                statusText,
                style: AppTypography.title.copyWith(color: statusColor),
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            FilledButton(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(labels.openSettings),
            ),
            if (showManualSteps) ...[
              const SizedBox(height: AppSpacing.m),
              Text(labels.manualTitle, style: AppTypography.title),
              const SizedBox(height: AppSpacing.s),
              Text(
                manualSteps,
                style: AppTypography.body.copyWith(fontSize: 17),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.surface,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Text(text, style: AppTypography.body.copyWith(fontSize: 16)),
        ),
      );
}
