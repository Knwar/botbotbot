import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';

String _mmss(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

final labels = DsApprovalLabels(
  approvalHeading: 'Approval needed',
  highRiskTitle: 'High risk',
  highRiskMessage: 'This can change or delete things.',
  allowOnce: 'Allow once',
  alwaysAllow: 'Always allow',
  deny: 'Deny',
  expired: 'Expired',
  retry: 'Retry',
  unanswerable: 'Answer this on your server.',
  runAsTask: 'Run as task',
  alwaysConfirmTitle: 'Always allow?',
  alwaysConfirmBody: 'This creates a lasting rule.',
  alwaysConfirmAction: 'Create rule',
  cancel: 'Cancel',
  countdown: (d) => 'Expires in ${_mmss(d)}',
  countdownSemantics: (d) => 'Expires in ${d.inMinutes + 1} minutes',
);

const clarifyLabels = DsClarifyLabels(
  heading: 'Question',
  replyHint: 'Your reply',
  send: 'Send',
  expired: 'Expired',
  retry: 'Retry',
  unanswerable: 'Answer this on your server.',
  runAsTask: 'Run as task',
);

const inputs = [DsApprovalInput('Command', 'rm -rf build/')];

/// Loads the committed Roboto and Material Icons so goldens show real glyphs,
/// not the Ahem blocks. `monospace` is aliased to Roboto to stay deterministic.
Future<void> loadTestFonts() async {
  Future<ByteData> read(String f) async =>
      ByteData.sublistView(await File('test/fonts/$f').readAsBytes());
  for (final family in ['Roboto', 'monospace']) {
    final l = FontLoader(family);
    for (final f in ['Regular', 'Medium', 'Bold']) {
      l.addFont(read('Roboto-$f.ttf'));
    }
    await l.load();
  }
  // The bundled families, under the names a package font is registered as.
  for (final (family, files) in [
    ('Inter', ['Inter-Regular', 'Inter-Medium', 'Inter-SemiBold']),
    (
      'SpaceGrotesk',
      ['SpaceGrotesk-Medium', 'SpaceGrotesk-SemiBold', 'SpaceGrotesk-Bold'],
    ),
    ('JetBrainsMono', ['JetBrainsMono-Regular', 'JetBrainsMono-Medium']),
  ]) {
    final l = FontLoader('packages/design_system/$family');
    for (final f in files) {
      l.addFont(File('fonts/$f.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await l.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(read('MaterialIcons-Regular.otf'));
  await icons.load();
}
