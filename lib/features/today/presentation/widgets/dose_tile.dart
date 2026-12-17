import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/constants/sizes.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../reminder/presentation/widgets/taken_button_widget.dart';

/// Where a dose sits in today's routine.
enum DoseTileStatus { taken, due, upcoming }

/// Today-specific dose card composed from shared controls.
class DoseTile extends StatelessWidget {
  const DoseTile({
    super.key,
    required this.time,
    required this.name,
    required this.detail,
    required this.status,
    required this.doseId,
    required this.medicineId,
    required this.profileId,
    required this.scheduledAt,
    this.onTaken,
    this.onTakenAt,
    this.onSnooze,
    this.onTap,
  });

  final String time;
  final String name;
  final String detail;
  final DoseTileStatus status;
  final String doseId;
  final String medicineId;
  final String profileId;
  final DateTime scheduledAt;
  final Future<bool> Function()? onTaken;
  final Future<bool> Function(DateTime actualTime)? onTakenAt;
  final VoidCallback? onSnooze;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDue = status == DoseTileStatus.due;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final BorderRadius borderRadius = BorderRadius.circular(
      AppSizes.cardRadius,
    );

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: isDue
            ? const BorderSide(
                color: AppColors.primary,
                width: AppSizes.selectedBorderWidth,
              )
            : const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Padding(
          padding: isDue
              ? const EdgeInsets.all(AppSpacing.l)
              : const EdgeInsets.symmetric(
                  horizontal: AppSpacing.l,
                  vertical: AppSpacing.m,
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    time,
                    style: AppTypography.title.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title,
                        ),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  _statusPill(l10n),
                ],
              ),
              if (isDue) ...[
                const SizedBox(height: AppSpacing.m),
                TakenButtonWidget(
                  doseId: doseId,
                  medicineId: medicineId,
                  medicineName: name,
                  profileId: profileId,
                  scheduledAt: scheduledAt,
                  onTaken: onTaken,
                  showFeedback: false,
                ),
                const SizedBox(height: AppSpacing.s),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: onSnooze,
                    child: Text(l10n.doseSnooze),
                  ),
                ),
                if (onTakenAt != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    child: TextButton.icon(
                      onPressed: () async {
                        final TimeOfDay? picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(scheduledAt),
                        );
                        if (picked == null) return;
                        final DateTime actualTime = DateTime(
                          scheduledAt.year,
                          scheduledAt.month,
                          scheduledAt.day,
                          picked.hour,
                          picked.minute,
                        );
                        await onTakenAt!(actualTime);
                      },
                      icon: const Icon(Icons.access_time, size: 18),
                      label: Text(l10n.doseLogActualTime),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill(AppLocalizations l10n) => switch (status) {
        DoseTileStatus.taken => StatusChip(
            icon: Icons.check,
            label: l10n.doseTaken,
            color: AppColors.statusGood,
            backgroundColor: AppColors.statusGoodBackground,
          ),
        DoseTileStatus.due => StatusChip(
            icon: Icons.schedule,
            label: l10n.statusDue,
            color: AppColors.statusDue,
            backgroundColor: AppColors.statusDueBackground,
          ),
        DoseTileStatus.upcoming => StatusChip(
            icon: Icons.schedule,
            label: l10n.doseUpcoming,
            color: AppColors.textSecondary,
            backgroundColor: AppColors.line,
          ),
      };
}
