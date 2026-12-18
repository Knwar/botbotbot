import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG relative luminance.
double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

Widget _host(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? DsTheme.dark(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('palette contrast (4.5:1 for text)', () {
    for (final (name, p) in [
      ('dark', DsPaletteData.dark),
      ('light', DsPaletteData.light),
    ]) {
      test(name, () {
        final pairs = <(String, Color, Color)>[
          ('text/background', p.text, p.background),
          ('textMuted/background', p.textMuted, p.background),
          ('textFaint/background', p.textFaint, p.background),
          ('textMuted/surface', p.textMuted, p.surface),
          ('textMuted/chrome', p.textMuted, p.chrome),
          ('accent/background', p.accent, p.background),
          ('onAccent/accent', p.onAccent, p.accent),
          ('accent/accentSurface', p.accent, p.accentSurface),
          ('warn/warnSurface', p.warn, p.warnSurface),
          ('ok/okSurface', p.ok, p.okSurface),
          ('ok/background', p.ok, p.background),
          ('danger/background', p.danger, p.background),
          ('danger/dangerSurface', p.danger, p.dangerSurface),
          ('background/text', p.background, p.text),
        ];
        for (final (label, fg, bg) in pairs) {
          expect(
            _contrast(fg, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$name $label',
          );
        }
      });
    }
  });

  group('faces', () {
    test('avatar round-trips and unknown values are null', () {
      for (final f in DsFace.values) {
        expect(DsFace.fromAvatar(f.avatar), f);
      }
      expect(DsFace.fromAvatar(null), isNull);
      expect(DsFace.fromAvatar('https://x/y.png'), isNull);
      expect(DsFace.fromAvatar('face:nope'), isNull);
    });

    test('forId is stable and shuffle always changes the face', () {
      expect(DsFace.forId('scout'), DsFace.forId('scout'));
      final r = math.Random(1);
      for (final f in DsFace.values) {
        expect(DsFace.shuffle(f, r), isNot(f));
      }
    });

    test('hex colours parse and print', () {
      expect(dsParseHex('#7FB2F0'), DsBotColors.blue);
      expect(dsParseHex('7FB2F0'), isNull);
      expect(dsHex(DsBotColors.orange), '#F0A04B');
    });

    testWidgets('a face paints and is hidden from screen readers', (t) async {
      await t.pumpWidget(
        _host(const BotFace(color: DsBotColors.blue, face: DsFace.zigzag)),
      );
      expect(find.byType(CustomPaint), findsWidgets);
      expect(find.byType(ExcludeSemantics), findsWidgets);
    });
  });

  testWidgets('DsSwitch toggles and reads as a switch', (t) async {
    var on = false;
    await t.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, set) => DsSwitch(
            value: on,
            label: 'Release watch enabled',
            onChanged: (v) => set(() => on = v),
          ),
        ),
      ),
    );
    final handle = t.ensureSemantics();
    expect(
      t.getSemantics(find.byType(DsSwitch)),
      matchesSemantics(
        label: 'Release watch enabled',
        hasToggledState: true,
        isToggled: false,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await t.tap(find.byType(DsSwitch));
    await t.pumpAndSettle();
    expect(on, isTrue);
    handle.dispose();
  });

  testWidgets('DsSegmented reports the tapped value', (t) async {
    String? picked;
    await t.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: DsSegmented<String>(
            segments: const [
              DsSegment('fresh', 'Fresh'),
              DsSegment('clone', 'Clone a bot'),
            ],
            selected: 'fresh',
            onChanged: (v) => picked = v,
          ),
        ),
      ),
    );
    await t.tap(find.text('Clone a bot'));
    expect(picked, 'clone');
  });

  testWidgets('rows, pills, tags and tiles lay out at 2x text', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: DsTheme.dark(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: ListView(
              children: [
                const DsScreenTitle('Chats'),
                const DsSectionLabel('Task threads · 3'),
                DsNavRow(
                  label: 'Models and providers',
                  value: 'qwen-local',
                  monoValue: true,
                  onTap: () {},
                ),
                DsFilterPill(label: 'Running 2', selected: true, onTap: () {}),
                DsToggleChip(
                  label: 'Web search',
                  selected: true,
                  onChanged: (_) {},
                ),
                const DsTag('Needs you'),
                const DsTag('Running a task', tone: DsTone.ok, filled: true),
                const DsCountBadge(3),
                const Row(
                  children: [
                    Expanded(
                      child: DsStatTile(value: '3', label: 'Tasks'),
                    ),
                    Expanded(
                      child: DsStatTile(value: '42', label: 'Memories'),
                    ),
                  ],
                ),
                const DsCard(
                  tone: DsTone.warn,
                  header: 'Needs your OK',
                  headerIcon: Icons.warning_amber_rounded,
                  child: Text('git clone'),
                ),
                const DsProgressBar(value: 0.4),
                const RoomFace(
                  colors: [
                    DsBotColors.blue,
                    DsBotColors.purple,
                    DsBotColors.green,
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
  });
}
