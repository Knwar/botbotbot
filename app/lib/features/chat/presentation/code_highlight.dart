import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// What a piece of code is made of, for colouring it.
enum CodeToken { plain, keyword, string, comment, number, type }

/// A small syntax highlighter: comments, strings, numbers, keywords and
/// capitalised names, for the languages bots write most. It splits [code]
/// into runs of one token kind each; joined, they are [code] again.
///
/// [language] is a fence name (`dart`, `py`, `sh`, ...) or a file
/// extension; unknown ones get the C-like rules, which read most code well
/// enough, and `text`/`txt`/`log` none.
List<(CodeToken, String)> highlightCode(String code, String? language) {
  final lang = _languageOf(language);
  if (lang == null) return [(CodeToken.plain, code)];
  final out = <(CodeToken, String)>[];
  void add(CodeToken t, String s) {
    if (s.isEmpty) return;
    if (out.isNotEmpty && out.last.$1 == t) {
      out[out.length - 1] = (t, out.last.$2 + s);
    } else {
      out.add((t, s));
    }
  }

  var i = 0;
  final n = code.length;
  while (i < n) {
    final rest = code.substring(i);
    final comment = lang.comment.matchAsPrefix(rest);
    if (comment != null) {
      add(CodeToken.comment, comment[0]!);
      i += comment[0]!.length;
      continue;
    }
    final string = lang.string.matchAsPrefix(rest);
    if (string != null) {
      add(CodeToken.string, string[0]!);
      i += string[0]!.length;
      continue;
    }
    final number = _number.matchAsPrefix(rest);
    if (number != null && (i == 0 || !_wordChar.hasMatch(code[i - 1]))) {
      add(CodeToken.number, number[0]!);
      i += number[0]!.length;
      continue;
    }
    final word = _word.matchAsPrefix(rest);
    if (word != null) {
      final w = word[0]!;
      add(
        lang.keywords.contains(w)
            ? CodeToken.keyword
            : lang.types && w[0].toUpperCase() == w[0] && w[0] != '_'
            ? CodeToken.type
            : CodeToken.plain,
        w,
      );
      i += w.length;
      continue;
    }
    add(CodeToken.plain, code[i]);
    i++;
  }
  return out;
}

/// [code] as coloured spans in the app's palette.
TextSpan highlightedSpan(
  BuildContext context,
  String code,
  String? language, {
  TextStyle? style,
}) {
  final p = DsPalette.of(context);
  final colors = {
    CodeToken.plain: null,
    CodeToken.keyword: p.accent,
    CodeToken.string: p.ok,
    CodeToken.comment: p.textFaint,
    CodeToken.number: p.warn,
    CodeToken.type: Color.lerp(p.text, p.accent, 0.45),
  };
  return TextSpan(
    style: style,
    children: [
      for (final (t, s) in highlightCode(code, language))
        TextSpan(
          text: s,
          style: colors[t] == null
              ? null
              : TextStyle(
                  color: colors[t],
                  fontStyle: t == CodeToken.comment ? FontStyle.italic : null,
                ),
        ),
    ],
  );
}

/// The language of a file [path], for [highlightCode]: its extension.
String? languageOfPath(String? path) {
  if (path == null) return null;
  final name = path.split(RegExp(r'[/\\]')).last;
  final dot = name.lastIndexOf('.');
  if (dot < 0) return name == 'Dockerfile' || name == 'Makefile' ? 'sh' : null;
  return name.substring(dot + 1).toLowerCase();
}

final _number = RegExp(r'0[xX][0-9a-fA-F_]+|\d[\d_]*(\.\d+)?([eE][+-]?\d+)?');
final _word = RegExp(r'[A-Za-z_$][A-Za-z0-9_$]*');
final _wordChar = RegExp(r'[A-Za-z0-9_$]');

class _Lang {
  const _Lang({
    required this.keywords,
    required this.comment,
    required this.string,
    this.types = true,
  });
  final Set<String> keywords;
  final RegExp comment;
  final RegExp string;

  /// Capitalised names are types (not in shell or SQL).
  final bool types;
}

final _cComment = RegExp(r'//[^\n]*|/\*[\s\S]*?(\*/|$)');
final _hashComment = RegExp(r'#[^\n]*');
final _cString = RegExp(
  r'''"(?:[^"\\\n]|\\.)*"?|'(?:[^'\\\n]|\\.)*'?|`(?:[^`\\]|\\.)*`?''',
);
final _pyString = RegExp(
  r'''[rbfuRBFU]{0,2}("""[\s\S]*?("""|$)|\'\'\'[\s\S]*?(\'\'\'|$)|"(?:[^"\\\n]|\\.)*"?|'(?:[^'\\\n]|\\.)*'?)''',
);

const _cKeywords = {
  'abstract',
  'as',
  'async',
  'await',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'default',
  'do',
  'else',
  'enum',
  'export',
  'extends',
  'false',
  'final',
  'finally',
  'fn',
  'for',
  'func',
  'function',
  'go',
  'if',
  'impl',
  'implements',
  'import',
  'in',
  'interface',
  'let',
  'match',
  'mut',
  'new',
  'null',
  'package',
  'private',
  'protected',
  'pub',
  'public',
  'return',
  'static',
  'struct',
  'super',
  'switch',
  'this',
  'throw',
  'trait',
  'true',
  'try',
  'type',
  'typeof',
  'use',
  'var',
  'void',
  'while',
  'with',
  'yield',
  'late',
  'required',
  'nil',
  'self',
  'undefined',
  'int',
  'double',
  'bool',
  'string',
  'char',
  'float',
  'long',
  'defer',
  'chan',
  'select',
  'module',
  'from',
  'of',
  'extern',
  'unsafe',
  'where',
  'loop',
  'crate',
};
const _pyKeywords = {
  'and',
  'as',
  'assert',
  'async',
  'await',
  'break',
  'class',
  'continue',
  'def',
  'del',
  'elif',
  'else',
  'except',
  'False',
  'finally',
  'for',
  'from',
  'global',
  'if',
  'import',
  'in',
  'is',
  'lambda',
  'None',
  'nonlocal',
  'not',
  'or',
  'pass',
  'raise',
  'return',
  'True',
  'try',
  'while',
  'with',
  'yield',
  'match',
  'case',
  'self',
};
const _shKeywords = {
  'if',
  'then',
  'else',
  'elif',
  'fi',
  'for',
  'while',
  'until',
  'do',
  'done',
  'case',
  'esac',
  'in',
  'function',
  'return',
  'export',
  'local',
  'echo',
  'cd',
  'sudo',
  'set',
  'unset',
  'source',
  'exit',
  'true',
  'false',
};
const _sqlKeywords = {
  'select',
  'from',
  'where',
  'and',
  'or',
  'not',
  'insert',
  'into',
  'values',
  'update',
  'set',
  'delete',
  'create',
  'table',
  'drop',
  'alter',
  'join',
  'left',
  'right',
  'inner',
  'outer',
  'on',
  'group',
  'by',
  'order',
  'limit',
  'as',
  'null',
  'is',
  'in',
  'having',
  'distinct',
  'union',
  'primary',
  'key',
  'SELECT',
  'FROM',
  'WHERE',
  'AND',
  'OR',
  'NOT',
  'INSERT',
  'INTO',
  'VALUES',
  'UPDATE',
  'SET',
  'DELETE',
  'CREATE',
  'TABLE',
  'DROP',
  'ALTER',
  'JOIN',
  'LEFT',
  'RIGHT',
  'INNER',
  'OUTER',
  'ON',
  'GROUP',
  'BY',
  'ORDER',
  'LIMIT',
  'AS',
  'NULL',
  'IS',
  'IN',
  'HAVING',
  'DISTINCT',
  'UNION',
  'PRIMARY',
  'KEY',
};
const _jsonKeywords = {'true', 'false', 'null'};

final _c = _Lang(keywords: _cKeywords, comment: _cComment, string: _cString);
final _py = _Lang(
  keywords: _pyKeywords,
  comment: _hashComment,
  string: _pyString,
);
final _sh = _Lang(
  keywords: _shKeywords,
  comment: _hashComment,
  string: _cString,
  types: false,
);
final _yaml = _Lang(
  keywords: _jsonKeywords,
  comment: _hashComment,
  string: _cString,
  types: false,
);
final _sql = _Lang(
  keywords: _sqlKeywords,
  comment: RegExp(r'--[^\n]*|/\*[\s\S]*?(\*/|$)'),
  string: _cString,
  types: false,
);
final _json = _Lang(
  keywords: _jsonKeywords,
  comment: RegExp(r'(?!)'),
  string: _cString,
  types: false,
);

_Lang? _languageOf(String? language) {
  final l = (language ?? '').trim().toLowerCase();
  return switch (l) {
    'text' || 'txt' || 'plain' || 'plaintext' || 'log' || 'output' => null,
    'py' || 'python' || 'python3' || 'rb' || 'ruby' => _py,
    'sh' ||
    'bash' ||
    'zsh' ||
    'shell' ||
    'console' ||
    'fish' ||
    'ps1' ||
    'powershell' ||
    'dockerfile' ||
    'makefile' ||
    'env' => _sh,
    'yaml' || 'yml' || 'toml' || 'ini' || 'conf' || 'cfg' => _yaml,
    'sql' => _sql,
    'json' || 'jsonc' || 'json5' => _json,
    _ => _c,
  };
}
