import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../machine/presentation/restart_gateway.dart';
import '../../shared/bot_avatar.dart';
import '../application/integrations_providers.dart';

/// The "restart to apply" card of the Integrations screens: shown once a
/// change waits on a gateway restart.
class IntegrationsRestartCard extends ConsumerWidget {
  const IntegrationsRestartCard({super.key, this.onRestarted});

  final VoidCallback? onRestarted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (!ref.watch(integrationsRestartProvider)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: DsCard(
        key: const ValueKey('integrations-restart'),
        tone: DsTone.warn,
        child: Row(
          children: [
            Expanded(child: Text(l10n.controlCapRestartNeeded)),
            const SizedBox(width: DsSpacing.s),
            FilledButton(
              onPressed: () async {
                if (await confirmAndRestartGateway(context, ref)) {
                  ref.read(integrationsRestartProvider.notifier).clear();
                  onRestarted?.call();
                }
              },
              child: Text(l10n.controlRestart),
            ),
          ],
        ),
      ),
    );
  }
}

/// Which bot a screen acts on: each bot's face, after an "All bots" pill
/// when [allowAll] (null is all bots).
class BotSelector extends StatelessWidget {
  const BotSelector({
    super.key,
    required this.bots,
    required this.selected,
    required this.onChanged,
    this.allowAll = true,
  });

  final List<api.Bot> bots;
  final String? selected;
  final ValueChanged<String?> onChanged;
  final bool allowAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          if (allowAll) ...[
            DsFilterPill(
              label: l10n.controlCapAllBots,
              selected: selected == null,
              onTap: () => onChanged(null),
              height: 36,
            ),
            const SizedBox(width: 6),
          ],
          for (final b in bots)
            Semantics(
              button: true,
              selected: selected == b.id,
              label: l10n.controlCapBotOnly(b.displayName),
              excludeSemantics: true,
              child: Tooltip(
                message: l10n.controlCapBotOnly(b.displayName),
                child: InkResponse(
                  key: ValueKey('bot-${b.id}'),
                  onTap: () => onChanged(b.id),
                  radius: 24,
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected == b.id ? p.accent : p.background,
                        width: 2,
                      ),
                    ),
                    child: BotAvatar(bot: b, size: 32),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A secret: masked with a show button; [saved] says one is stored (never
/// sent back to the phone), so leaving it blank keeps it.
class SecretField extends StatefulWidget {
  const SecretField({
    super.key,
    required this.controller,
    this.saved = false,
    this.hintText,
    this.onChanged,
  });

  final TextEditingController controller;
  final bool saved;
  final String? hintText;
  final ValueChanged<String>? onChanged;

  @override
  State<SecretField> createState() => _SecretFieldState();
}

class _SecretFieldState extends State<SecretField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextField(
      controller: widget.controller,
      obscureText: !_shown,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: widget.onChanged,
      style: DsTheme.mono(context, size: 15),
      decoration: InputDecoration(
        hintText: widget.saved ? l10n.messagingSecretSaved : widget.hintText,
        suffixIcon: IconButton(
          tooltip: _shown ? l10n.messagingHide : l10n.messagingShow,
          icon: Icon(
            _shown ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          ),
          onPressed: () => setState(() => _shown = !_shown),
        ),
      ),
    );
  }
}

/// A field's label above it, muted.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: DsPalette.of(context).textMuted,
      ),
    ),
  );
}

/// A muted help line under a field.
class FieldHelp extends StatelessWidget {
  const FieldHelp(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, color: DsPalette.of(context).textMuted),
    ),
  );
}
