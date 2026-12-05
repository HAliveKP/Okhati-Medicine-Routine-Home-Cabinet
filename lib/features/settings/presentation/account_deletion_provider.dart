import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_account_deletion_repository.dart';
import '../domain/repositories/account_deletion_repository.dart';

final accountDeletionRepositoryProvider = Provider<AccountDeletionRepository>(
  (ref) => FirebaseAccountDeletionRepository(),
);
