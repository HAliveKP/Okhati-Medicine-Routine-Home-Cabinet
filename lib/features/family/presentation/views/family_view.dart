import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/spacing.dart';
import '../../../../core/di/providers.dart' show familyMembersProvider;
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/family_live_models.dart';
import '../../domain/models/family_member.dart';
import '../profile_providers.dart';
import '../active_profile_provider.dart';

class FamilyView extends ConsumerWidget {
  const FamilyView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<FamilyProfile>> members =
        ref.watch(familyMembersProvider);
    final family = ref.watch(familyContextProvider).valueOrNull;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(l10n.familyTitle, style: AppTypography.headingLarge),
        actions: [
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
            ),
            tooltip: l10n.familyFamilyAlerts,
            onPressed: () => context.push(AppRoutes.familyAlerts),
            icon: const Icon(Icons.notifications_outlined),
          ),
          const SizedBox(width: 12),
        ],
      ),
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
                  if (family != null) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.gradientEnd,
                            AppColors.gradientStart,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.surface,
                            child: Icon(
                              Icons.people_outline,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              family.name.isEmpty
                                  ? l10n.familyTitle
                                  : family.name,
                              style: AppTypography.heading
                                  .copyWith(color: AppColors.surface),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const _ManagedProfiles(),
                  Text(
                    l10n.familyProfiles,
                    style: AppTypography.title.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  for (final FamilyProfile profile in profiles)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(28),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primaryTint,
                            child: Text(_initial(profile.name)),
                          ),
                          title: Text(profile.name),
                          subtitle: Text(_roleLabel(l10n, profile.role)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              context.push(AppRoutes.member(profile.id)),
                        ),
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
                  TextButton.icon(
                    onPressed: () => context.push(AppRoutes.manageMembers),
                    icon: const Icon(Icons.manage_accounts_outlined),
                    label: Text(l10n.familyManageMembers),
                  ),
                  TextButton.icon(
                    onPressed: () => context.push(AppRoutes.familyAlerts),
                    icon: const Icon(Icons.notifications_outlined),
                    label: Text(l10n.familyFamilyAlerts),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, AppLocalizations l10n) => ListView(
        padding: const EdgeInsets.all(AppSpacing.pageInset),
        children: [
          const _ManagedProfiles(),
          const Icon(Icons.people_outline, size: 56, color: AppColors.primary),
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

class _ManagedProfiles extends ConsumerWidget {
  const _ManagedProfiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familyState = ref.watch(familyContextProvider);
    final family = familyState.valueOrNull;
    final profiles = ref.watch(managedProfilesProvider);
    final selected = ref.watch(activeProfileProvider);
    if (family == null) {
      if (familyState.isLoading || familyState.hasError) {
        return const SizedBox.shrink();
      }
      return FilledButton.icon(
        icon: const Icon(Icons.group_add_outlined),
        label: const Text('Create family'),
        onPressed: () async {
          try {
            await FirebaseFunctions.instance
                .httpsCallable('createFamily')
                .call();
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Could not create family. Please try again.'),
                ),
              );
            }
          }
        },
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        profiles.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('Could not load profiles.'),
          data: (items) => Column(
            children: [
              if (selected != null)
                TextButton(
                  onPressed: () =>
                      ref.read(activeProfileProvider.notifier).state = null,
                  child: const Text('Switch to my profile'),
                ),
              for (final profile in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(28),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primaryTint,
                        child: Text(
                          profile.initials,
                          style: const TextStyle(color: AppColors.primary),
                        ),
                      ),
                      title: Text(profile.name, style: AppTypography.title),
                      subtitle:
                          Text(profile.relationship, style: AppTypography.body),
                      trailing: selected?.id == profile.id
                          ? const Icon(Icons.check, color: AppColors.statusGood)
                          : const Icon(Icons.chevron_right),
                      onTap: () => ref
                          .read(activeProfileProvider.notifier)
                          .state = profile,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (family.canManage)
          OutlinedButton.icon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => _ProfileDialog(family: family),
            ),
            icon: const Icon(Icons.person_add),
            label: const Text('Add profile'),
          ),
      ],
    );
  }
}

class _ProfileDialog extends ConsumerStatefulWidget {
  const _ProfileDialog({required this.family});
  final FamilyContext family;
  @override
  ConsumerState<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends ConsumerState<_ProfileDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _relationship = TextEditingController();
  String _avatar = 'initials';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _relationship.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final family = ref.read(familyContextProvider).valueOrNull;
    if (family == null || !family.canManage || family.id != widget.family.id) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(profileRepositoryProvider).create(
            familyId: family.id,
            name: _name.text,
            relationship: _relationship.text,
            avatar: _avatar,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save profile.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add profile'),
        content: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name'
                      : null,
                ),
                TextFormField(
                  controller: _relationship,
                  decoration: const InputDecoration(labelText: 'Relationship'),
                ),
                DropdownButton<String>(
                  value: _avatar,
                  items: const [
                    DropdownMenuItem(
                      value: 'initials',
                      child: Text('Initials'),
                    ),
                    DropdownMenuItem(value: 'person', child: Text('Person')),
                    DropdownMenuItem(value: 'favorite', child: Text('Heart')),
                  ],
                  onChanged: (value) =>
                      setState(() => _avatar = value ?? 'initials'),
                ),
                if (_error != null) Text(_error!),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      );
}
