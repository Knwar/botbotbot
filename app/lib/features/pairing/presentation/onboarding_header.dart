import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';

/// Where the user is in the first-run flow: connect, notifications, say hi.
class OnboardingProgress extends StatelessWidget {
  const OnboardingProgress({super.key, required this.step});

  /// 1, 2 or 3.
  final int step;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    return Semantics(
      label: l10n.onboardingStep(step),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 3; i++) ...[
                if (i > 1) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= step ? p.accent : p.surfaceRaised,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: DsSpacing.s),
          Text(
            l10n.onboardingSteps,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

/// The big heading and intro of an onboarding step.
class OnboardingIntro extends StatelessWidget {
  const OnboardingIntro({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: DsTheme.display(context, size: 42)),
      ),
      const SizedBox(height: DsSpacing.s + 2),
      DefaultTextStyle.merge(
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: DsPalette.of(context).textMuted),
        child: body,
      ),
    ],
  );
}
