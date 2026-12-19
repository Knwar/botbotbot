/// This app's version (keep in step with `version:` in pubspec.yaml; a test
/// checks it). The `minAppVersion` in capabilities is compared with it.
const appVersion = '0.0.1';

/// The only `apiVersion` this app speaks (spec §8).
const supportedApiVersion = 1;

/// Compares `x.y.z` versions (a `+build` or `-pre` suffix is ignored; a
/// missing part counts as 0). Negative when [a] is older than [b].
int compareVersions(String a, String b) {
  List<int> parts(String v) {
    final core = v.split(RegExp(r'[+-]')).first.split('.');
    return [for (var i = 0; i < 3; i++) i < core.length ? _int(core[i]) : 0];
  }

  final pa = parts(a);
  final pb = parts(b);
  for (var i = 0; i < 3; i++) {
    if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
  }
  return 0;
}

int _int(String s) => int.tryParse(s) ?? 0;

/// Whether this app can talk to a machine with [apiVersion] and
/// [minAppVersion]: false means "update needed".
bool isServerCompatible({
  required int apiVersion,
  required String? minAppVersion,
  String app = appVersion,
}) =>
    apiVersion == supportedApiVersion &&
    (minAppVersion == null || compareVersions(app, minAppVersion) >= 0);
