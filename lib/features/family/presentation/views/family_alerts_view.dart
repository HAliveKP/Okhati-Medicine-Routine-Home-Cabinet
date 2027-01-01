import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../domain/models/family_live_models.dart';
import '../../domain/models/managed_profile.dart';
import '../profile_providers.dart';

enum FamilyAlertKind { missed, stock, expired }

final familyAlertPreferencesProvider =
    StreamProvider<Map<String, dynamic>>((ref) {
  final uid = ref.watch(authUserProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value(const {});
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map(
        (doc) => Map<String, dynamic>.from(
          doc.data()?['familyAlertPreferences'] as Map? ?? const {},
        ),
      );
});

/// Classifies a cabinet item using the same thresholds as the cabinet.
Set<FamilyAlertKind> cabinetAlertKinds(
  Map<String, dynamic> medicine,
  DateTime now,
) {
  final result = <FamilyAlertKind>{};
  final quantity = medicine['quantity'] as num?;
  final threshold = medicine['alertAt'] as num? ?? 10;
  if (quantity != null && quantity <= threshold) {
    result.add(FamilyAlertKind.stock);
  }
  final expiry = medicine['expiryDate'];
  final date = expiry is Timestamp
      ? expiry.toDate()
      : expiry is DateTime
          ? expiry
          : null;
  final today = DateTime(now.year, now.month, now.day);
  if (date != null &&
      DateTime(date.year, date.month, date.day).isBefore(today)) {
    result.add(FamilyAlertKind.expired);
  }
  return result;
}

class FamilyAlertsView extends ConsumerStatefulWidget {
  const FamilyAlertsView({super.key});

  @override
  ConsumerState<FamilyAlertsView> createState() => _FamilyAlertsViewState();
}

class _FamilyAlertsViewState extends ConsumerState<FamilyAlertsView> {
  FamilyAlertKind? _filter;
  Future<void> _settings(List<(String, String)> profiles) async {
    if (profiles.isEmpty) return;
    final l = AppLocalizations.of(context);
    String selected = profiles.first.$1;
    final prefs = Map<String, dynamic>.from(
      ref.read(familyAlertPreferencesProvider).valueOrNull ?? const {},
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(l.familyAlertsFilter),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                value: selected,
                items: [
                  for (final p in profiles)
                    DropdownMenuItem(value: p.$1, child: Text(p.$2)),
                ],
                onChanged: (value) {
                  if (value != null) update(() => selected = value);
                },
              ),
              for (final kind in FamilyAlertKind.values)
                SwitchListTile(
                  title: Text(_label(l, kind)),
                  value: (prefs[selected] as Map?)?[kind.name] != false,
                  onChanged: (enabled) async {
                    final values = Map<String, dynamic>.from(
                      prefs[selected] as Map? ?? const {},
                    );
                    values[kind.name] = enabled;
                    update(() => prefs[selected] = values);
                    try {
                      final uid = FirebaseAuth.instance.currentUser?.uid;
                      if (uid == null) throw StateError('Sign in required');
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .set(
                        {
                          'familyAlertPreferences': {selected: values},
                        },
                        SetOptions(merge: true),
                      );
                    } catch (_) {
                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(content: Text(l.commonErrorBody)),
                        );
                      }
                    }
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l.commonBack),
            ),
          ],
        ),
      ),
    );
  }

  String _label(AppLocalizations l, FamilyAlertKind? kind) => switch (kind) {
        null => l.familyAlertsFilterAll,
        FamilyAlertKind.missed => l.familyAlertsFilterMissed,
        FamilyAlertKind.stock => l.familyAlertsFilterStock,
        FamilyAlertKind.expired => l.familyAlertsFilterExpired,
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final members = ref.watch(familyMembersProvider);
    final managed = ref.watch(managedProfilesProvider);
    final family = ref.watch(familyContextProvider).valueOrNull;
    final prefs =
        ref.watch(familyAlertPreferencesProvider).valueOrNull ?? const {};
    final profiles = <(String, String)>[
      for (final account in members.valueOrNull ?? <FamilyProfile>[])
        (account.id, account.name),
      for (final profile in managed.valueOrNull ?? <ManagedProfile>[])
        (profile.id, profile.name),
    ];
    Set<FamilyAlertKind> enabled(String id) => FamilyAlertKind.values
        .where(
          (kind) => (prefs[id] as Map<String, dynamic>?)?[kind.name] != false,
        )
        .where((kind) => _filter == null || _filter == kind)
        .toSet();
    return Scaffold(
      appBar: AppBar(
        title: Text(l.familyAlertsTitle),
        actions: [
          IconButton(
            onPressed: () => _settings(profiles),
            tooltip: l.familyAlertsFilter,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final kind in <FamilyAlertKind?>[
                  null,
                  ...FamilyAlertKind.values,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_label(l, kind)),
                      selected: _filter == kind,
                      onSelected: (_) => setState(() => _filter = kind),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: members.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(familyMembersProvider),
                  child: Text(l.commonRetry),
                ),
              ),
              data: (accounts) {
                final profiles =
                    managed.valueOrNull ?? const <ManagedProfile>[];
                if (accounts.isEmpty && profiles.isEmpty) {
                  return Center(
                    child: TextButton(
                      onPressed: () => context.go(AppRoutes.family),
                      child: Text(l.familyEmptyTitle),
                    ),
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final account in accounts)
                      _AlertSection(
                        name: account.name,
                        root: 'users/${account.id}',
                        kinds: enabled(account.id),
                      ),
                    if (family != null)
                      for (final profile in profiles)
                        _AlertSection(
                          name: profile.name,
                          root: 'families/${family.id}/profiles/${profile.id}',
                          kinds: enabled(profile.id),
                        ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertSection extends StatelessWidget {
  const _AlertSection({
    required this.name,
    required this.root,
    required this.kinds,
  });
  final String name;
  final String root;
  final Set<FamilyAlertKind> kinds;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final db = FirebaseFirestore.instance;
    final since = DateTime.now().subtract(const Duration(days: 7));
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('$root/medicines').snapshots(),
      builder: (context, medicines) =>
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db
            .collection('$root/doseLogs')
            .where(
              'scheduledAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(since),
            )
            .snapshots(),
        builder: (context, logs) {
          final rows = <(String, FamilyAlertKind)>[];
          for (final doc in medicines.data?.docs ??
              <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
            for (final kind in cabinetAlertKinds(doc.data(), DateTime.now())
                .intersection(kinds)) {
              rows.add((doc.data()['name'] as String? ?? '', kind));
            }
          }
          if (kinds.contains(FamilyAlertKind.missed)) {
            for (final doc in logs.data?.docs ??
                <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
              if (doc.data()['status'] == 'missed') {
                rows.add(
                  (
                    doc.data()['medicineName'] as String? ?? '',
                    FamilyAlertKind.missed
                  ),
                );
              }
            }
          }
          return Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (medicines.hasError || logs.hasError)
                  ListTile(title: Text(l.commonErrorBody))
                else if (!medicines.hasData || !logs.hasData)
                  const LinearProgressIndicator()
                else if (rows.isEmpty)
                  ListTile(title: Text(l.statusGood))
                else
                  for (final (medicine, kind) in rows)
                    ListTile(
                      leading: const Icon(Icons.notifications_outlined),
                      title: Text(medicine),
                      subtitle: Text(
                        switch (kind) {
                          FamilyAlertKind.missed => l.familyAlertsFilterMissed,
                          FamilyAlertKind.stock => l.familyAlertsFilterStock,
                          FamilyAlertKind.expired =>
                            l.familyAlertsFilterExpired,
                        },
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
