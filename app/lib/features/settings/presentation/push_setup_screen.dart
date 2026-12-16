import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/flavor/flavor.dart';
import '../../../core/push/push_providers.dart';
import '../../../core/push/push_service.dart';
import '../../../data/remote/providers.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../pairing/presentation/onboarding_header.dart';

/// Push setup: a checklist (install ntfy, log in to it, turn on, test), shown
/// after pairing and from settings (spec §8). It ends when the test
/// notification has arrived.
class PushSetupScreen extends ConsumerStatefulWidget {
  const PushSetupScreen({super.key, this.onboarding = false});

  /// Reached from pairing (leave to home) rather than from settings (back).
  final bool onboarding;

  @override
  ConsumerState<PushSetupScreen> createState() => _PushSetupScreenState();
}

class _PushSetupScreenState extends ConsumerState<PushSetupScreen> {
  @override
  void initState() {
    super.initState();
    if (ref.read(flavorProvider) != Flavor.store) {
      Future.microtask(
        () => ref.read(pushServiceProvider).refreshDistributors(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (ref.watch(flavorProvider) == Flavor.store) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.pushSetupTitle)),
        body: Center(child: Text(l10n.pushSetupNotAvailable)),
      );
    }
    final service = ref.watch(pushServiceProvider);
    final ntfyUrl = ref.watch(capabilitiesProvider).value?.ntfyUrl;
    return Scaffold(
      appBar: AppBar(
        title: widget.onboarding ? null : Text(l10n.pushSetupTitle),
      ),
      body: ListenableBuilder(
        listenable: service,
        builder: (context, _) {
          final s = service.state;
          final registered = s.registration == PushStep.done;
          final received = s.test == TestPush.received;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              DsSpacing.screen,
              DsSpacing.s,
              DsSpacing.screen,
              DsSpacing.l,
            ),
            children: [
              if (widget.onboarding) ...[
                const OnboardingProgress(step: 2),
                const SizedBox(height: DsSpacing.xl),
                OnboardingIntro(
                  title: l10n.pushSetupTitle,
                  body: Text(l10n.pushSetupIntro),
                ),
              ] else
                Text(l10n.pushSetupIntro),
              const SizedBox(height: DsSpacing.l),
              _Step(
                done: s.distributors?.isNotEmpty ?? false,
                title: l10n.pushSetupStepInstall,
                body: s.distributors == null
                    ? null
                    : s.noDistributor
                    ? l10n.pushSetupStepInstallMissing
                    : l10n.pushSetupStepInstallFound(s.distributors!.first),
              ),
              _Step(
                done: registered,
                title: l10n.pushSetupStepLogin,
                body: [
                  l10n.pushSetupStepLoginBody,
                  if (ntfyUrl != null) l10n.pushSetupServer(ntfyUrl),
                ].join('\n'),
              ),
              _Step(
                done: registered,
                title: l10n.pushSetupStepRegister,
                body: switch (s.registration) {
                  PushStep.done => l10n.pushSetupRegistered,
                  PushStep.failed => l10n.pushSetupRegisterFailed,
                  _ => null,
                },
                action: registered || s.noDistributor || s.distributors == null
                    ? null
                    : FilledButton(
                        onPressed: s.registration == PushStep.working
                            ? null
                            : () => service.turnOn(
                                s.distributor ?? s.distributors!.first,
                              ),
                        child: Text(l10n.pushSetupTurnOn),
                      ),
              ),
              _Step(
                done: received,
                title: l10n.pushSetupStepTest,
                body: switch (s.test) {
                  TestPush.received => l10n.pushSetupTestReceived,
                  TestPush.sending ||
                  TestPush.waiting => l10n.pushSetupTestWaiting,
                  TestPush.timedOut => l10n.pushSetupTestTimedOut,
                  TestPush.failed => l10n.pushSetupTestFailed,
                  TestPush.idle => null,
                },
                action: !registered || received
                    ? null
                    : FilledButton(
                        onPressed:
                            s.test == TestPush.sending ||
                                s.test == TestPush.waiting
                            ? null
                            : service.sendTest,
                        child: Text(l10n.pushSetupSendTest),
                      ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: service,
        builder: (context, _) {
          final received = service.state.test == TestPush.received;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                DsSpacing.screen,
                DsSpacing.s,
                DsSpacing.screen,
                DsSpacing.m,
              ),
              child: SizedBox(
                width: double.infinity,
                child: received
                    ? FilledButton(
                        onPressed: () => _leave(context),
                        child: Text(l10n.pushSetupDone),
                      )
                    : TextButton(
                        onPressed: () => _leave(context),
                        child: Text(l10n.pushSetupSkip),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _leave(BuildContext context) => !widget.onboarding && context.canPop()
      ? context.pop()
      : context.go(Routes.home);
}

class _Step extends StatelessWidget {
  const _Step({
    required this.done,
    required this.title,
    this.body,
    this.action,
  });

  final bool done;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(done ? Icons.check_circle : Icons.radio_button_unchecked),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (body != null) Text(body!),
              if (action != null)
                Padding(padding: const EdgeInsets.only(top: 8), child: action),
            ],
          ),
        ),
      ],
    ),
  );
}
