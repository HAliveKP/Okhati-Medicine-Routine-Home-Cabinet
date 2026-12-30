import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/family_live_models.dart';
import '../../domain/models/family_member.dart';
import '../../../../core/di/providers.dart';

class FamilyView extends ConsumerWidget {
  const FamilyView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<FamilyProfile>> members =
        ref.watch(familyMembersProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(l10n.familyTitle)),
      body: members.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.pageInset),
            child: Text(l10n.commonErrorBody, style: AppTypography.body),
          ),
        ),
        data: (List<FamilyProfile> profiles) => profiles.isEmpty
            ? _emptyState(context, l10n)
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                children: [
                  Text(
                    l10n.familyProfiles,
                    style: AppTypography.title.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  for (final FamilyProfile profile in profiles)
                    Card(
                      color: AppColors.surface,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryTint,
                          child: Text(_initial(profile.name)),
                        ),
                        title: Text(profile.name),
                        subtitle: Text(_roleLabel(l10n, profile.role)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(AppRoutes.member(profile.id)),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.l),
                  FilledButton.icon(
                    onPressed: () => context.push(AppRoutes.invite),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: Text(l10n.familyInviteMember),
                  ),
                  TextButton.icon(
                    onPressed: () => context.push(AppRoutes.joinFamily),
                    icon: const Icon(Icons.group_add_outlined),
                    label: Text(l10n.familyJoinFamily),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, AppLocalizations l10n) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.people_outline,
                  size: 56, color: AppColors.primary),
              const SizedBox(height: AppSpacing.l),
              Text(l10n.familyEmptyTitle, style: AppTypography.heading),
              const SizedBox(height: AppSpacing.s),
              Text(l10n.familyEmptyBody, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.l),
              FilledButton.icon(
                onPressed: () => context.push(AppRoutes.joinFamily),
                icon: const Icon(Icons.group_add_outlined),
                label: Text(l10n.familyJoinFamily),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.invite),
                child: Text(l10n.familyInviteMember),
              ),
            ],
          ),
        ),
      );

  String _roleLabel(AppLocalizations l10n, FamilyRole role) => switch (role) {
        FamilyRole.owner => l10n.familyRoleOwner,
        FamilyRole.editor => l10n.inviteEditor,
        FamilyRole.viewer => l10n.inviteViewer,
      };

  String _initial(String name) => name.trim().isEmpty
      ? '?'
      : String.fromCharCode(name.trim().runes.first).toUpperCase();
}
