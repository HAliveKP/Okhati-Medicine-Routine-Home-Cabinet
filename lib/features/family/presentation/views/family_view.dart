import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/managed_profile.dart';
import '../profile_providers.dart';

class FamilyView extends ConsumerWidget {
  const FamilyView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final family = ref.watch(familyContextProvider);
    final profiles = ref.watch(managedProfilesProvider);
    final current = family.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Family')),
      body: profiles.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => const Center(child: Text('Could not load profiles.')),
        data: (items) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (current?.canManage == true)
              FilledButton.icon(
                onPressed: () => _addProfile(context, ref, current!),
                icon: const Icon(Icons.person_add),
                label: const Text('Add profile'),
              ),
            for (final profile in items)
              ListTile(
                leading: CircleAvatar(child: switch (profile.avatar) {
                  'person' => const Icon(Icons.person),
                  'favorite' => const Icon(Icons.favorite),
                  _ => Text(profile.initials),
                }),
                title: Text(profile.name),
                subtitle: Text(profile.relationship),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _addProfile(BuildContext context, WidgetRef ref, FamilyContext family) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ProfileDialog(family: family),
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
    if (family == null || !family.canManage || family.id != widget.family.id) return;
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(profileRepositoryProvider).create(
        familyId: family.id, name: _name.text, relationship: _relationship.text,
        avatar: _avatar,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() { _saving = false; _error = 'Could not save profile.'; });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add profile'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Name'),
            validator: (value) => value == null || value.trim().isEmpty ? 'Enter a name' : null),
          TextFormField(controller: _relationship,
            decoration: const InputDecoration(labelText: 'Relationship')),
          DropdownButton<String>(
            value: _avatar,
            items: const [
              DropdownMenuItem(value: 'initials', child: Text('Initials')),
              DropdownMenuItem(value: 'person', child: Text('Person')),
              DropdownMenuItem(value: 'favorite', child: Text('Heart')),
            ],
            onChanged: (value) => setState(() => _avatar = value ?? 'initials'),
          ),
          if (_error != null) Text(_error!),
        ],
      )),
    ),
    actions: [
      TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
      FilledButton(onPressed: _saving ? null : _save, child: const Text('Save')),
    ],
  );
}
