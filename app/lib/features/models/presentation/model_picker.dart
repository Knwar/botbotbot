import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../application/models_providers.dart';

/// What [pickModel] returns for its [followLabel] row: no model of its own,
/// the same as Hermes (the server reads an empty model that way).
const followDefault = ('', '');

/// Picks a model of a provider that can serve now (connected, key saved or
/// signed in). Returns (provider id, model), or null when dismissed. With a
/// [followLabel], a first row returns [followDefault]; pass it as [current]
/// to mark that row.
Future<(String, String)?> pickModel(
  BuildContext context, {
  required String title,
  required api.Models models,
  (String, String)? current,
  String? followLabel,
  String? note,
}) => showModalBottomSheet<(String, String)>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final usable = [
      for (final provider in models.providers)
        if (providerUsable(provider) && provider.models.isNotEmpty) provider,
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(
            title,
            style: DsTheme.display(context, size: 20, weight: FontWeight.w600),
          ),
          if (note != null)
            Padding(
              key: const ValueKey('model-picker-note'),
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
              child: Text(
                note,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: p.textMuted,
                ),
              ),
            ),
          if (followLabel != null)
            ListTile(
              key: const ValueKey('model-follow-default'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(followLabel),
              trailing: current == followDefault
                  ? Icon(Icons.check_rounded, color: p.accent)
                  : null,
              onTap: () => Navigator.pop(context, followDefault),
            ),
          if (usable.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.m),
              child: Text(
                l10n.controlModelsNoneUsable,
                style: TextStyle(color: p.textMuted),
              ),
            ),
          for (final provider in usable) ...[
            DsSectionLabel(provider.name),
            for (final model in provider.models)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: Text(model, style: DsTheme.mono(context, size: 14)),
                trailing: current == (provider.id, model)
                    ? Icon(Icons.check_rounded, color: p.accent)
                    : null,
                onTap: () => Navigator.pop(context, (provider.id, model)),
              ),
          ],
        ],
      ),
    );
  },
);
