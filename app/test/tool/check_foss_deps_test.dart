import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Tests tool/check_foss_deps.sh against saved dependency trees, so the CI
/// gate is known to fail when it should (not only to pass).
void main() {
  const embedding =
      r'+--- io.flutter:flutter_embedding_release:1.0.0-4d35714800';

  Future<ProcessResult> check(String tree) async {
    final dir = await Directory.systemTemp.createTemp('foss_deps');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/deps.txt')..writeAsStringSync(tree);
    return Process.run('bash', ['tool/check_foss_deps.sh', file.path]);
  }

  test('passes a tree without Google libraries', () async {
    final result = await check('''
$embedding
|    \\--- com.google.guava:listenablefuture:1.0
''');
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  for (final lib in [
    'com.google.firebase:firebase-messaging:25.0.0',
    'com.google.android.gms:play-services-base:18.7.0',
    'com.google.mlkit:barcode-scanning:17.3.0',
  ]) {
    test('fails on $lib', () async {
      final result = await check('''
$embedding
+--- project :some_plugin
|    \\--- $lib
''');
      expect(result.exitCode, 1);
      expect(result.stderr, contains(lib));
    });
  }

  test('fails on an incomplete tree instead of passing it', () async {
    final result = await check('');
    expect(result.exitCode, 2);
  });
}
