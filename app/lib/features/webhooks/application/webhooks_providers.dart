import 'package:companion_api/companion_api.dart' as api;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/remote/management.dart';

/// Hermes's webhooks, whether the listener is on, and their latest runs
/// (`GET /webhooks`).
final webhooksProvider = FutureProvider.autoDispose<api.Webhooks>(
  (ref) => manage(() => ref.watch(apiClientProvider).getWebhooks()),
);

/// Hands text to the phone's share sheet (a webhook's URL and secret).
/// Tests replace it.
final shareTextProvider = Provider<Future<void> Function(String text)>(
  (ref) =>
      (text) => SharePlus.instance.share(ShareParams(text: text)),
);

/// A webhook's address for outside services: the full URL when the machine
/// says where its listener is published, else its path on the listener.
String webhookAddress(api.Webhook w) => w.url ?? w.path;
