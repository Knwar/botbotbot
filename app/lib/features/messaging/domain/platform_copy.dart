import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';

/// A generic icon for a messaging platform (no brand marks).
IconData platformIcon(String id) => switch (id) {
  'telegram' => Icons.send_rounded,
  'discord' => Icons.forum_rounded,
  'slack' => Icons.tag_rounded,
  'whatsapp' || 'whatsapp_cloud' => Icons.chat_rounded,
  'signal' => Icons.shield_outlined,
  'matrix' => Icons.grid_view_rounded,
  'mattermost' => Icons.groups_rounded,
  'email' => Icons.mail_outline_rounded,
  'sms' => Icons.sms_outlined,
  'bluebubbles' => Icons.phone_iphone_rounded,
  _ => Icons.chat_bubble_outline_rounded,
};

/// What it takes to connect [p], in plain words; Hermes's own line for a
/// platform the app has no words for.
String platformHelp(AppLocalizations l10n, api.MessagingPlatform p) =>
    switch (p.id) {
      'telegram' => l10n.messagingHelpTelegram,
      'discord' => l10n.messagingHelpDiscord,
      'slack' => l10n.messagingHelpSlack,
      'whatsapp' => l10n.messagingHelpWhatsapp,
      'whatsapp_cloud' => l10n.messagingHelpWhatsappCloud,
      'signal' => l10n.messagingHelpSignal,
      'matrix' => l10n.messagingHelpMatrix,
      'mattermost' => l10n.messagingHelpMattermost,
      'email' => l10n.messagingHelpEmail,
      'sms' => l10n.messagingHelpSms,
      'bluebubbles' => l10n.messagingHelpBluebubbles,
      _ => p.description,
    };

/// How a platform is doing, as the app says it.
enum PlatformStatus {
  connected,
  connecting,
  restart,
  setup,
  off,
  stopped,
  error,
}

PlatformStatus statusOf(api.MessagingPlatform p) => switch (p.state) {
  _ when !p.enabled => PlatformStatus.off,
  'connected' || 'shared' => PlatformStatus.connected,
  'connecting' || 'retrying' || 'starting' => PlatformStatus.connecting,
  'pending_restart' => PlatformStatus.restart,
  'not_configured' => PlatformStatus.setup,
  'disabled' => PlatformStatus.off,
  'gateway_stopped' => PlatformStatus.stopped,
  _ when !p.configured => PlatformStatus.setup,
  _ => PlatformStatus.error,
};

String statusLabel(AppLocalizations l10n, PlatformStatus s) => switch (s) {
  PlatformStatus.connected => l10n.messagingStatusConnected,
  PlatformStatus.connecting => l10n.messagingStatusConnecting,
  PlatformStatus.restart => l10n.messagingStatusRestart,
  PlatformStatus.setup => l10n.messagingStatusSetup,
  PlatformStatus.off => l10n.messagingStatusOff,
  PlatformStatus.stopped => l10n.messagingStatusStopped,
  PlatformStatus.error => l10n.messagingStatusError,
};

DsTone statusTone(PlatformStatus s) => switch (s) {
  PlatformStatus.connected => DsTone.ok,
  PlatformStatus.connecting => DsTone.accent,
  PlatformStatus.restart || PlatformStatus.setup => DsTone.warn,
  PlatformStatus.stopped => DsTone.warn,
  PlatformStatus.off => DsTone.neutral,
  PlatformStatus.error => DsTone.danger,
};

/// A platform the bot uses or was set up for: on, or with settings saved.
bool isConnected(api.MessagingPlatform p) =>
    p.enabled || p.configured || p.fields.any((f) => f.set2);

/// A platform's name for the request lists ("telegram" → "Telegram").
String platformName(String id, [List<api.MessagingPlatform>? known]) {
  for (final p in known ?? const <api.MessagingPlatform>[]) {
    if (p.id == id) return p.name;
  }
  return switch (id) {
    'whatsapp' => 'WhatsApp',
    'sms' => 'SMS',
    'bluebubbles' => 'BlueBubbles',
    _ =>
      id.isEmpty
          ? id
          : id
                .split('_')
                .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
                .join(' '),
  };
}

/// A comma-separated allowlist as its entries.
List<String> splitList(String? value) => [
  for (final v in (value ?? '').split(','))
    if (v.trim().isNotEmpty) v.trim(),
];
