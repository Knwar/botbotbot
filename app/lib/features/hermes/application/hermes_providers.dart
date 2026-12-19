import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/remote/management.dart';

/// The active Hermes machine (`GET /hermes/connection`): how it is reached,
/// this phone's sign-in, each requirement checked now, the features it has
/// and its bots.
final hermesConnectionProvider =
    FutureProvider.autoDispose<api.HermesConnection>(
      (ref) => manage(() => ref.watch(apiClientProvider).getHermesConnection()),
    );

/// The number of requirements that are missing.
int missingChecks(api.HermesConnection c) =>
    c.checks.where((x) => x.status == api.HermesCheckStatus.missing).length;
