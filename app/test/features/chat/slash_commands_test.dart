import 'package:botbotbot/features/chat/presentation/slash_commands.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const all = SlashCommand.values;

  test('a command and its text are read; others are plain text', () {
    expect(parseSlash('/model', all), (command: SlashCommand.model, arg: ''));
    expect(parseSlash('  /Reasoning  high ', all), (
      command: SlashCommand.reasoning,
      arg: 'high',
    ));
    expect(parseSlash('/queue then\nsummarise it', all), (
      command: SlashCommand.queue,
      arg: 'then\nsummarise it',
    ));
    expect(parseSlash('/new', all)?.command, SlashCommand.newChat);
    // Not offered, unknown, or not a command: sent as written.
    expect(parseSlash('/stop', [SlashCommand.model]), isNull);
    expect(parseSlash('/compress', all), isNull);
    expect(parseSlash('use /model here', all), isNull);
    expect(parseSlash('/', all), isNull);
  });

  test('suggestions follow what is typed after the slash', () {
    expect(slashSuggestions('/', all), all);
    expect(slashSuggestions('/s', all), [
      SlashCommand.stop,
      SlashCommand.steer,
      SlashCommand.skills,
    ]);
    expect(slashSuggestions('/MOD', all), [SlashCommand.model]);
    expect(slashSuggestions('/model ', all), isEmpty);
    expect(slashSuggestions('hi', all), isEmpty);
    expect(slashSuggestions('/zzz', all), isEmpty);
    expect(slashSuggestions('/s', [SlashCommand.skills]), [
      SlashCommand.skills,
    ]);
  });
}
