import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/family_group.dart';
import '../../domain/models/family_member.dart';
import '../family_group_provider.dart';

class ManageMembersView extends ConsumerStatefulWidget {
  const ManageMembersView({super.key});

  @override
  ConsumerState<ManageMembersView> createState() => _ManageMembersViewState();
}

class _ManageMembersViewState extends ConsumerState<ManageMembersView> {
  bool _busy = false;

  Future<void> _perform(String action, {String? memberId, String? role}) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          action == 'leave'
              ? l10n.manageLeaveConfirmTitle
              : action == 'transfer'
                  ? 'Transfer ownership?'
                  : action == 'role'
                      ? 'Change access role?'
                      : l10n.manageRemove,
        ),
        content: Text(
          action == 'leave'
              ? l10n.manageLeaveConfirmBody
              : action == 'transfer'
                  ? 'The new owner will manage members. You will become an editor.'
                  : action == 'role'
                      ? 'This changes the member’s access to shared profiles.'
                      : 'This member will immediately lose access to the family.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await FirebaseFunctions.instance
          .httpsCallable('manageFamilyMember')
          .call({
        'action': action,
        if (memberId != null) 'memberId': memberId,
        if (role != null) 'role': role,
      });
      if (!mounted) return;
      if (action == 'leave') {
        context.go(AppRoutes.family);
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Family updated.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update the family. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final group = ref.watch(myFamilyGroupProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(l10n.manageMembersTitle)),
      body: group.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(child: Text(l10n.commonErrorBody)),
        data: (FamilyGroup? family) {
          if (family == null) return Center(child: Text(l10n.familyEmptyTitle));
          final owner = family.myRole == FamilyRole.owner;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l10n.manageMembersMembers,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final member in family.members)
                Card(
                  child: ListTile(
                    leading:
                        const CircleAvatar(child: Icon(Icons.person_outline)),
                    title: Text(member.name),
                    subtitle: Text(
                      switch (member.role) {
                        FamilyRole.owner => l10n.familyRoleOwner,
                        FamilyRole.editor => l10n.familyRoleEditor,
                        FamilyRole.viewer => l10n.familyRoleViewer,
                      },
                    ),
                    trailing: owner && member.role != FamilyRole.owner
                        ? PopupMenuButton<String>(
                            enabled: !_busy,
                            tooltip: l10n.familyManageMembers,
                            onSelected: (value) {
                              if (value == 'editor' || value == 'viewer') {
                                _perform(
                                  'role',
                                  memberId: member.id,
                                  role: value,
                                );
                              } else {
                                _perform(value, memberId: member.id);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'editor',
                                child: Text(l10n.familyRoleEditor),
                              ),
                              PopupMenuItem(
                                value: 'viewer',
                                child: Text(l10n.familyRoleViewer),
                              ),
                              const PopupMenuItem(
                                value: 'transfer',
                                child: Text('Transfer ownership'),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Text(l10n.manageRemove),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
              const SizedBox(height: 16),
              if (owner)
                const Text(
                  'Transfer ownership to another member before leaving the family.',
                )
              else
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _perform('leave'),
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.manageLeave),
                ),
              if (_busy) const LinearProgressIndicator(),
            ],
          );
        },
      ),
    );
  }
}
