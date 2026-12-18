import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('accents', () {
    for (final accent in DsAccent.values) {
      for (final (name, base) in [
        ('dark', DsPaletteData.dark),
        ('black', DsPaletteData.black),
        ('light', DsPaletteData.light),
      ]) {
        test('${accent.name} on $name stays readable', () {
          final p = base.withAccent(accent);
          expect(contrast(p.accent, p.background), greaterThanOrEqualTo(4.5));
          expect(contrast(p.accent, p.surface), greaterThanOrEqualTo(4.5));
          expect(contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
          expect(contrast(p.text, p.accentSurface), greaterThanOrEqualTo(4.5));
        });
      }
    }

    test('gold is the palette as designed', () {
      expect(DsPaletteData.dark.withAccent(DsAccent.gold), DsPaletteData.dark);
      expect(
        DsPaletteData.light.withAccent(DsAccent.gold).accent,
        DsPaletteData.light.accent,
      );
    });

    test('themes take the accent and the black screen', () {
      final t = DsTheme.dark(accent: DsAccent.teal, black: true);
      expect(t.scaffoldBackgroundColor, const Color(0xFF000000));
      expect(t.colorScheme.primary, DsAccent.teal.dark);
      expect(
        DsTheme.light(accent: DsAccent.blue).colorScheme.primary,
        DsAccent.blue.light,
      );
    });

    test('the black palette keeps its text readable', () {
      const p = DsPaletteData.black;
      expect(contrast(p.textFaint, p.background), greaterThanOrEqualTo(4.5));
      expect(contrast(p.textMuted, p.surface), greaterThanOrEqualTo(4.5));
    });
  });

  group('generated pictures', () {
    test('a seed always draws the same picture', () {
      expect(dsSeedHash('scout'), dsSeedHash('scout'));
      expect(dsSeedHash(''), 0x811c9dc5);
      expect(DsAvatarSpec.fromSeed('a1b2c3'), DsAvatarSpec.fromSeed('a1b2c3'));
    });

    test('seeds give varied pictures', () {
      final specs = {
        for (var i = 0; i < 60; i++) DsAvatarSpec.fromSeed('seed-$i'),
      };
      expect(specs.length, greaterThan(40));
      expect({
        for (final s in specs) s.pattern,
      }, hasLength(DsAvatarPattern.values.length));
      expect({for (final s in specs) s.face}, hasLength(DsFace.values.length));
    });

    test('the gradient never runs into the bot\'s own colour', () {
      for (var i = 0; i < 100; i++) {
        final spec = DsAvatarSpec.fromSeed('s$i', base: DsBotColors.blue);
        expect(spec.partner, isNot(DsBotColors.blue));
      }
    });

    test('a chosen face wins over the seed\'s', () {
      expect(DsAvatarSpec.fromSeed('x', face: DsFace.oh).face, DsFace.oh);
    });

    test('random seeds are 12 hex digits', () {
      final s = DsAvatarSpec.randomSeed(math.Random(1));
      expect(s, matches(RegExp(r'^[0-9a-f]{12}$')));
      expect(DsAvatarSpec.randomSeed(math.Random(2)), isNot(s));
    });

    testWidgets('draws at 24 and 96 px', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              GeneratedAvatar(color: DsBotColors.green, seed: 'a', size: 24),
              GeneratedAvatar(color: DsBotColors.green, seed: 'b', size: 96),
            ],
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(GeneratedAvatar).first),
        const Size(24, 24),
      );
      expect(
        tester.getSize(find.byType(GeneratedAvatar).last),
        const Size(96, 96),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('backdrops', () {
    test('are found by id', () {
      expect(DsBackdrop.byId('dusk'), DsBackdrop.dusk);
      expect(DsBackdrop.byId('nope'), isNull);
      expect(DsBackdrop.byId(null), isNull);
    });

    for (final theme in [DsTheme.dark(), DsTheme.light()]) {
      testWidgets('every one paints (${theme.brightness.name})', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Column(
              children: [
                for (final b in DsBackdrop.values)
                  SizedBox(
                    height: 60,
                    width: 200,
                    child: DsBackdropView(backdrop: b),
                  ),
              ],
            ),
          ),
        );
        expect(
          find.byType(DsBackdropView),
          findsNWidgets(DsBackdrop.values.length),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
