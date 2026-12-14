import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards "all strings go through ARB" (spec §8): no widget in the app or the
/// design system is given a string literal for user-visible text.
void main() {
  // A string literal passed straight to a text-bearing widget or parameter.
  final literalText = RegExp(
    r'''(\bText\(|\bSelectableText\(|\b(tooltip|label|title|hintText|labelText|helperText|semanticLabel|message):)\s*['"]''',
  );

  List<File> dartSources(String dir) =>
      Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.contains('/l10n/gen/'))
          .where((f) => !f.path.endsWith('.g.dart'))
          .toList();

  test('lib/ and design_system have no hard-coded UI strings', () {
    final offenders = <String>[];
    for (final file in [
      ...dartSources('lib'),
      ...dartSources('packages/design_system/lib'),
    ]) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (literalText.hasMatch(lines[i])) {
          offenders.add('${file.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(offenders, isEmpty, reason: 'Move these strings to lib/l10n/*.arb');
  });

  test('the check catches a literal', () {
    expect(literalText.hasMatch("Text('Hello')"), isTrue);
    expect(literalText.hasMatch('tooltip: "Settings",'), isTrue);
    expect(literalText.hasMatch('Text(l10n.appTitle)'), isFalse);
  });
}
