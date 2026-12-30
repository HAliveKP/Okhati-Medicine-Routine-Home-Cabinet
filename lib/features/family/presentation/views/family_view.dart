import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/family_member.dart';
import '../family_group_provider.dart';

class FamilyView extends ConsumerStatefulWidget {
  const FamilyView({super.key});

  @override
  ConsumerState<FamilyView> createState() => _FamilyViewState();
}

class _FamilyViewState extends ConsumerState<FamilyView> {
  final _name = TextEditingController();
  bool _creating = false;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_name.text.trim().isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await ref.read(familyGroupRepositoryProvider).createGroup(_name.text);
      if (mounted)
        setState(() {
          _creating = false;
          _name.clear();
        });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final group = ref.watch(myFamilyGroupProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(l.familyTitle)),
      body: group.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
            child: TextButton(
                onPressed: () => ref.invalidate(myFamilyGroupProvider),
                child: Text(l.commonRetry))),
        data: (family) {
          if (family == null && _creating) {
            return ListView(padding: const EdgeInsets.all(20), children: [
              TextField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l.familyGroupName)),
              if (_failed) Text(l.familyCreateFailed),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: _saving ? null : _create,
                  child: _saving
                      ? const CircularProgressIndicator()
                      : Text(l.commonSave)),
              TextButton(
                  onPressed:
                      _saving ? null : () => setState(() => _creating = false),
                  child: Text(l.commonCancel)),
            ]);
          }
          if (family == null) {
            return Center(
                child: FilledButton(
                    onPressed: () => setState(() {
                          _creating = true;
                          _failed = false;
                        }),
                    child: Text(l.familyCreateGroup)));
          }
          return ListView(padding: const EdgeInsets.all(20), children: [
            Text(family.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            for (final member in family.members)
              Card(
                  child: ListTile(
                      title: Text(member.name),
                      subtitle: Text(switch (member.role) {
                        FamilyRole.owner => l.familyRoleOwner,
                        FamilyRole.editor => l.familyRoleEditor,
                        FamilyRole.viewer => l.familyRoleViewer,
                      }))),
            if (family.myRole == FamilyRole.owner ||
                family.myRole == FamilyRole.editor) ...[
              FilledButton(
                  onPressed: () => context.go(AppRoutes.invite),
                  child: Text(l.familyInviteMember)),
              OutlinedButton(onPressed: () {}, child: Text(l.familyAddProfile)),
            ],
          ]);
        },
      ),
    );
  }
}
