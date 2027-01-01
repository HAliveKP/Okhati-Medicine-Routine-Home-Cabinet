import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:okhati/core/di/providers.dart';
import 'package:okhati/features/family/data/routine_paths.dart';
import 'package:okhati/features/family/domain/models/managed_profile.dart';
import 'package:okhati/features/family/presentation/active_profile_provider.dart';

class _User implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCabinet {
  _FakeCabinet(this.path);
  final String path;
}

void main() {
  const parent = ManagedProfile(
    id: 'parent',
    familyId: 'family',
    name: 'Parent',
    relationship: 'Mother',
  );

  test(
      'switching scopes reads and writes separate cabinets and resets on sign-out',
      () async {
    final users = StreamController<User?>();
    final container = ProviderContainer(
      overrides: [
        authUserProvider.overrideWith((ref) => users.stream),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await users.close();
    });
    final scoped = Provider<_FakeCabinet>((ref) {
      final profile = ref.watch(activeProfileProvider);
      final uid = ref.watch(authUserProvider).valueOrNull?.uid ?? 'signed-out';
      return _FakeCabinet(RoutinePaths.pathFor(uid, profile));
    });
    container.listen(activeProfileProvider, (_, __) {});
    container.listen(scoped, (_, __) {});
    users.add(_User('alice'));
    await container.read(authUserProvider.future);
    final data = <String, List<String>>{};
    void add(String value) =>
        data.putIfAbsent(container.read(scoped).path, () => []).add(value);
    List<String> read() => data[container.read(scoped).path] ?? [];

    add('my medicine');
    expect(read(), ['my medicine']);
    container.read(activeProfileProvider.notifier).state = parent;
    expect(read(), isEmpty);
    add('parent dose');
    expect(container.read(scoped).path, 'families/family/profiles/parent');
    expect(read(), ['parent dose']);
    container.read(activeProfileProvider.notifier).state = null;
    expect(container.read(scoped).path, 'users/alice');
    expect(read(), ['my medicine']);

    container.read(activeProfileProvider.notifier).state = parent;
    users.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(activeProfileProvider), isNull);
  });
}
