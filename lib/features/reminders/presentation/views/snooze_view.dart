import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/sizes.dart';
import '../../../../core/constants/spacing.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/dose_log_request.dart';
import '../reminder_action_handler.dart';

class SnoozeView extends ConsumerStatefulWidget {
  const SnoozeView({
    super.key,
    this.payload,
    this.initialMinutes = 10,
  });

  final String? payload;
  final int initialMinutes;

  @override
  ConsumerState<SnoozeView> createState() => _SnoozeViewState();
}

class _SnoozeViewState extends ConsumerState<SnoozeView> {
  DoseLogRequest? _request;
  late int _selectedMinutes;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedMinutes = widget.initialMinutes;
    _request = _parsePayload(widget.payload);
  }

  @override
  void didUpdateWidget(covariant SnoozeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.payload != oldWidget.payload) {
      _request = _parsePayload(widget.payload);
    }
    if (widget.initialMinutes != oldWidget.initialMinutes) {
      _selectedMinutes = widget.initialMinutes;
    }
  }

  DoseLogRequest? _parsePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      return decodeDoseRequest(payload);
    } catch (_) {
      return null;
    }
  }

  Future<void> _selectDuration(int minutes) async {
    if (_isSubmitting) return;
    final String? payload = widget.payload;
    if (payload == null || payload.isEmpty || _request == null) {
      setState(() => _selectedMinutes = minutes);
      context.go(AppRoutes.snoozeAt(minutes));
      return;
    }

    setState(() {
      _selectedMinutes = minutes;
      _isSubmitting = true;
    });

    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final bool snoozed = await ref.read(reminderActionHandlerProvider).handle(
            action: 'snooze_$minutes',
            payload: payload,
          );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            snoozed ? l10n.snoozeConfirmed(minutes) : l10n.doseAlreadyLogged,
          ),
        ),
      );
      context.go(AppRoutes.today);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.commonErrorBody)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int routeMinutes = int.tryParse(
          GoRouterState.of(context).uri.queryParameters['minutes'] ?? '',
        ) ??
        _selectedMinutes;
    final int selected = _request != null ? _selectedMinutes : routeMinutes;

    final String medicineName =
        _request?.notificationTitle?.trim().isNotEmpty == true
            ? _request!.notificationTitle!.trim()
            : l10n.alarmMedicine;
    final String scheduledTime = _request != null
        ? _formatTime(_request!.scheduledAt)
        : l10n.alarmTime;

    return Scaffold(
      backgroundColor: AppColors.textPrimary,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            const Icon(
              Icons.schedule,
              color: AppColors.surface,
              size: AppSizes.snoozeIcon,
            ),
            const SizedBox(height: AppSpacing.m),
            Text(
              '$medicineName · $scheduledTime',
              style: AppTypography.title.copyWith(color: AppColors.surface),
            ),
            const Spacer(),
            _SnoozeChoices(
              selected: selected,
              l10n: l10n,
              isSubmitting: _isSubmitting,
              onSelect: _selectDuration,
              onCancel: () => context.go(
                _request != null ? AppRoutes.today : AppRoutes.alarmReminder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatTime(DateTime dt) =>
    '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

class _SnoozeChoices extends StatelessWidget {
  const _SnoozeChoices({
    required this.selected,
    required this.l10n,
    required this.isSubmitting,
    required this.onSelect,
    required this.onCancel,
  });

  final int selected;
  final AppLocalizations l10n;
  final bool isSubmitting;
  final ValueChanged<int> onSelect;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.l,
          AppSpacing.pageInset,
          AppSpacing.xl,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.entryCardRadius),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: AppSizes.snoozeHandleWidth,
                height: AppSpacing.s,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(AppSizes.chipRadius),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.l),
            Text(l10n.snoozeTitle, style: AppTypography.heading),
            const SizedBox(height: AppSpacing.l),
            _SnoozeOption(
              minutes: 5,
              label: l10n.snooze5,
              selected: selected == 5,
              enabled: !isSubmitting,
              onTap: () => onSelect(5),
            ),
            const SizedBox(height: AppSpacing.s),
            _SnoozeOption(
              minutes: 10,
              label: l10n.snooze10,
              selected: selected == 10,
              enabled: !isSubmitting,
              onTap: () => onSelect(10),
            ),
            const SizedBox(height: AppSpacing.s),
            _SnoozeOption(
              minutes: 15,
              label: l10n.snooze15,
              selected: selected == 15,
              enabled: !isSubmitting,
              onTap: () => onSelect(15),
            ),
            const SizedBox(height: AppSpacing.l),
            Center(
              child: TextButton(
                onPressed: isSubmitting ? null : onCancel,
                child: Text(l10n.snoozeCancel),
              ),
            ),
          ],
        ),
      );
}

class _SnoozeOption extends StatelessWidget {
  const _SnoozeOption({
    required this.minutes,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final int minutes;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppColors.primaryTint : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.entryCardRadius),
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? AppSizes.selectedBorderWidth : 1,
            ),
          ),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(AppSizes.entryCardRadius),
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(minHeight: AppSizes.buttonHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: AppTypography.title.copyWith(
                          color: selected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
