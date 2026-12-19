import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

import '../bots/hermes_json.dart';
import '../hermes_backend.dart';

/// A bot's config.yaml as text (`GET /api/config/raw`), where a `${VAR}`
/// stays a reference: `GET /api/config` gives the values instead.
Future<String> readRawConfig(HermesContext ctx, String bot) async =>
    jStr(jMap(await ctx.rest.get('/api/config/raw', bot: bot))['yaml']) ?? '';

/// Saves [text] as [bot]'s whole config.yaml (`PUT /api/config/raw`; Hermes
/// checks that it parses to a mapping).
Future<void> writeRawConfig(HermesContext ctx, String bot, String text) =>
    ctx.rest.put(
      '/api/config/raw',
      bot: bot,
      body: {'yaml_text': text, 'profile': bot},
    );

/// The parsed [text], or 409 `config_unreadable`.
Map<String, Object?> parseConfig(String text) {
  try {
    final doc = loadYaml(text);
    if (doc == null) return const {};
    if (doc is Map) return jMap(doc);
  } on YamlException {
    // Below.
  }
  throw const HermesProblem(
    409,
    'config_unreadable',
    'config.yaml does not parse; fix it in the config editor first',
  );
}

/// An editor over [text] that keeps what it does not change as it is.
YamlEditor configEditor(String text) {
  parseConfig(text);
  return YamlEditor(text.trim().isEmpty ? '{}\n' : text);
}

/// Sets [path] to [value], making the maps on the way.
void setAt(YamlEditor e, List<String> path, Object? value) {
  for (var i = 1; i < path.length; i++) {
    final parent = path.sublist(0, i);
    final node = e.parseAt(parent, orElse: () => wrapAsYamlNode(null));
    if (node is! YamlMap) e.update(parent, <String, Object?>{});
  }
  e.update(path, value);
}

/// Takes [path] out, when it is there.
void removeAt(YamlEditor e, List<String> path) {
  final parent = path.sublist(0, path.length - 1);
  final node = parent.isEmpty
      ? e.parseAt(const [])
      : e.parseAt(parent, orElse: () => wrapAsYamlNode(null));
  if (node is YamlMap && node.containsKey(path.last)) e.remove(path);
}

/// Takes the map at [path] out when nothing is left in it.
void removeIfEmpty(YamlEditor e, List<String> path) {
  final node = e.parseAt(path, orElse: () => wrapAsYamlNode(null));
  if (node is YamlMap && node.isEmpty) removeAt(e, path);
}
