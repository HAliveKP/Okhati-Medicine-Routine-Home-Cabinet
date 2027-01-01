import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/constants/sizes.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../reminder/presentation/widgets/taken_button_widget.dart';

/// Where a dose sits in today's routine.
enum DoseTileStatus { taken, due, upcoming, missed }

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
  final VoidCallback? onSnooze;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDue = status == DoseTileStatus.due;
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (isDue) {
      return _dueCard(context, l10n);
    }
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
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _dueCard(BuildContext context, AppLocalizations l10n) {
    final BorderRadius radius = BorderRadius.circular(28);
    final Widget taken = TakenButtonWidget(
      doseId: doseId,
      medicineId: medicineId,
      medicineName: name,
      profileId: profileId,
      scheduledAt: scheduledAt,
      onTaken: onTaken,
      showFeedback: false,
      onDarkSurface: true,
    );
    final Widget snooze = OutlinedButton(
      onPressed: onSnooze,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white, width: 1.5),
        minimumSize: const Size.fromHeight(48),
        shape: const StadiumBorder(),
      ),
      child: Text(l10n.doseSnooze),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gradientEnd, AppColors.gradientStart],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.all(Radius.circular(24)),
                        ),
                        child: Text(
                          '$time · ${l10n.statusDue}',
                          style: AppTypography.button.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.medication_outlined,
                      color: Colors.white,
                      size: 32,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: AppTypography.heading.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: AppTypography.body.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 260) {
                      return Column(
                        children: [
                          taken,
                          const SizedBox(height: 8),
                          snooze,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(flex: 3, child: taken),
                        const SizedBox(width: 8),
                        Expanded(flex: 2, child: snooze),
                      ],
                    );
                  },
                ),
              ],
            ),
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
        DoseTileStatus.missed => StatusChip(
            icon: Icons.warning_amber_outlined,
            label: l10n.doseMissed,
            color: AppColors.statusExpiring,
            backgroundColor: AppColors.statusExpiringBackground,
          ),
      };
}
