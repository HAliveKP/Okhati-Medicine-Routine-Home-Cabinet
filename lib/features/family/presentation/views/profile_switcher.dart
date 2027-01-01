import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_profile_switcher.dart';
import '../../domain/models/managed_profile.dart';
import '../active_profile_provider.dart';
import '../profile_providers.dart';

class ProfileSwitcher extends ConsumerWidget {
  const ProfileSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(activeProfileProvider);
    final profiles = ref.watch(managedProfilesProvider).valueOrNull ??
        const <ManagedProfile>[];
    final options = <AppProfileOption>[
      const AppProfileOption(id: 'me', name: 'Me', initials: 'M'),
      for (final p in profiles)
        AppProfileOption(
          id: p.id,
          name: p.name,
          initials: p.initials,
          subtitle: p.relationship,
        ),
      if (selected != null && !profiles.any((p) => p.id == selected.id))
        AppProfileOption(
          id: selected.id,
          name: selected.name,
          initials: selected.initials,
        ),
    ];
    return AppProfileSwitcher(
      profiles: options,
      selectedProfileId: selected?.id ?? 'me',
      semanticLabel: 'Switch profile',
      onSelected: (option) {
        if (option.id == 'me') {
          ref.read(activeProfileProvider.notifier).state = null;
        } else {
          final profile = profiles.where((p) => p.id == option.id).firstOrNull;
          if (profile != null) {
            ref.read(activeProfileProvider.notifier).state = profile;
          }
        }
      },
    );
  }
}
