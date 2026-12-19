import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

import '../hermes_backend.dart';
import '../models/endpoints_handlers.dart' show secretPlaceholder;

/// config.yaml as the app shows it: a secret written straight into the file
/// is replaced by `<kept on the machine>`, and put back when the edited
/// text is saved. The app never shows a key.
final _secretKey = RegExp(
  r'(^|_)(api_?key|key|token|secret|password|passwd|credentials?|auth|'
  r'private_key|client_secret|access_token|refresh_token)$',
  caseSensitive: false,
);
final _secretValue = RegExp(
  r'^(sk-|sk_|xox[abp]-|ghp_|gho_|github_pat_|AIza|hf_|glpat-|eyJ)'
  r'[A-Za-z0-9._-]{8,}',
);

/// `${VAR}` is fine to show: the value lives in `.env`.
final _envRef = RegExp(r'^\$\{[A-Za-z_][A-Za-z0-9_]*\}$');

bool _isSecret(Object? key, String value) {
  final v = value.trim();
  if (v.isEmpty || value == secretPlaceholder || _envRef.hasMatch(v)) {
    return false;
  }
  if (_secretValue.hasMatch(v)) return true;
  if (key is! String) return false;
  // `key_env: MODEL_API_KEY` names a variable; it is not one.
  if (key.toLowerCase().endsWith('_env')) return false;
  return _secretKey.hasMatch(key);
}

typedef _Scalar = ({List<Object?> path, String value});

/// Every string scalar under [node], with its path.
void _walk(YamlNode node, List<Object?> path, List<_Scalar> out) {
  if (node is YamlMap) {
    for (final e in node.nodes.entries) {
      final k = e.key;
      _walk(e.value, [...path, k is YamlNode ? k.value : k], out);
    }
  } else if (node is YamlList) {
    for (var i = 0; i < node.nodes.length; i++) {
      _walk(node.nodes[i], [...path, i], out);
    }
  } else if (node is YamlScalar && node.value is String) {
    out.add((path: path, value: node.value as String));
  }
}

YamlNode _parse(String text) {
  try {
    return loadYamlNode(text);
  } on YamlException catch (e) {
    final first = e.message.split('\n').first;
    throw HermesProblem(400, 'invalid_yaml', 'Not valid YAML: $first');
  }
}

List<_Scalar> _scalars(String text) {
  final out = <_Scalar>[];
  _walk(_parse(text), const [], out);
  return out;
}

/// [text] with its secrets masked, and how many there were. A file that
/// does not parse is masked line by line, so it can still be seen and
/// fixed.
({String yaml, int masked}) maskConfig(String text) {
  final List<_Scalar> scalars;
  try {
    scalars = _scalars(text);
  } on HermesProblem {
    var masked = 0;
    final lines = [
      for (final line in text.split('\n'))
        () {
          final m = RegExp(r'''^(\s*-?\s*)([A-Za-z0-9_.-]+)(\s*:\s*)(.+)$''')
              .firstMatch(line);
          if (m != null &&
              _isSecret(
                m[2],
                m[4]!.replaceAll(RegExp(r'''^["']|["']$'''), ''),
              )) {
            masked++;
            return '${m[1]}${m[2]}${m[3]}"$secretPlaceholder"';
          }
          return line;
        }(),
    ];
    return (yaml: lines.join('\n'), masked: masked);
  }
  final secrets = [
    for (final s in scalars)
      if (_isSecret(s.path.lastOrNull, s.value)) s,
  ];
  if (secrets.isEmpty) return (yaml: text, masked: 0);
  final e = YamlEditor(text);
  for (final s in secrets) {
    e.update(s.path, secretPlaceholder);
  }
  return (yaml: e.toString(), masked: secrets.length);
}

bool _samePath(List<Object?> a, List<Object?> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if ('${a[i]}' != '${b[i]}') return false;
  }
  return true;
}

/// The edited text with each placeholder replaced by the secret at the
/// same place in [current] (the file on the machine). A placeholder
/// anywhere else is refused: the secret it stood for is not known there.
String restoreSecrets(String edited, String current) {
  final now = _scalars(edited);
  if (!edited.contains(secretPlaceholder)) return edited;
  List<_Scalar> before;
  try {
    before = _scalars(current);
  } on HermesProblem {
    before = const [];
  }
  final e = YamlEditor(edited);
  for (final s in now) {
    if (s.value != secretPlaceholder) continue;
    final orig = before.where((b) => _samePath(b.path, s.path)).firstOrNull;
    if (orig == null || !_isSecret(orig.path.lastOrNull, orig.value)) {
      throw HermesProblem(
        400,
        'secret_placeholder_moved',
        '${s.path.join('.')}: "$secretPlaceholder" stands for a secret only '
            'where it was; set the value under API keys instead',
      );
    }
    e.update(s.path, orig.value);
  }
  return e.toString();
}
