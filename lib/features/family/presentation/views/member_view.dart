import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/family_live_models.dart';

class MemberView extends ConsumerWidget {
  const MemberView({super.key, required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<MemberTodaySnapshot> state =
        ref.watch(memberTodayProvider(profileId));
    final List<FamilyProfile> profiles =
        ref.watch(familyMembersProvider).value ?? const [];
    String name = l10n.memberTitle;
    for (final FamilyProfile profile in profiles) {
      if (profile.id == profileId) {
        name = profile.name;
        break;
      }
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(name)),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.pageInset),
            child: Text(l10n.commonErrorBody),
          ),
        ),
        data: (MemberTodaySnapshot snapshot) => ListView(
          padding: const EdgeInsets.all(AppSpacing.pageInset),
          children: [
            Text(
              l10n.memberToday,
              style: AppTypography.title.copyWith(fontSize: 14),
            ),
            if (snapshot.isFromCache) ...[
              const SizedBox(height: AppSpacing.m),
              Container(
                padding: const EdgeInsets.all(AppSpacing.m),
                decoration: BoxDecoration(
                  color: AppColors.statusDueBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_outlined),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(child: Text(l10n.memberOfflineOutOfDate)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.m),
            if (snapshot.doses.isEmpty)
              Card(
                color: AppColors.surface,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  child: Text(l10n.todayEmptyTitle),
                ),
              )
            else
              for (final MemberDose dose in snapshot.doses)
                Card(
                  color: AppColors.surface,
                  child: ListTile(
                    leading: Text(
                      DateFormat.jm(l10n.localeName).format(dose.scheduledAt),
                      style: AppTypography.title
                          .copyWith(color: AppColors.primary),
                    ),
                    title: Text(dose.medicineName),
                    subtitle: Text(dose.strength),
                    trailing: _StatusBadge(status: dose.status, l10n: l10n),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status, required this.l10n});
  final MemberDoseStatus status;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String label, Color color) = switch (status) {
      MemberDoseStatus.taken => (
          Icons.check_circle,
          l10n.doseTaken,
          AppColors.statusGood
        ),
      MemberDoseStatus.missed => (
          Icons.error_outline,
          l10n.doseMissed,
          AppColors.statusExpiring
        ),
      MemberDoseStatus.skipped => (
          Icons.remove_circle_outline,
          l10n.historyStatusSkipped,
          AppColors.textSecondary
        ),
      MemberDoseStatus.pending => (
          Icons.schedule,
          l10n.memberPending,
          AppColors.statusDue
        ),
    };
    return Semantics(
      label: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}
