/// Reading Hermes's JSON without trusting its shape: each helper gives a
/// safe value (empty, null or false) when a field is missing or of another
/// type.
library;

Map<String, Object?> jMap(Object? v) =>
    v is Map ? v.cast<String, Object?>() : const <String, Object?>{};

List<Object?> jList(Object? v) => v is List ? v : const <Object?>[];

/// The maps in a list (other entries are skipped).
List<Map<String, Object?>> jMaps(Object? v) => [
  for (final x in jList(v))
    if (x is Map) x.cast<String, Object?>(),
];

/// The non-empty strings in a list.
List<String> jStrings(Object? v) => [
  for (final x in jList(v))
    if (x is String && x.trim().isNotEmpty) x,
];

String? jStr(Object? v) => v is String ? v : null;

/// A string with something in it, trimmed; else null.
String? jText(Object? v) =>
    v is String && v.trim().isNotEmpty ? v.trim() : null;

num? jNum(Object? v) => v is num ? v : null;

bool jBool(Object? v) => v == true;

/// Unix seconds (Hermes's timestamps) as an ISO date, or null.
String? isoOfSeconds(Object? v) => v is num
    ? DateTime.fromMillisecondsSinceEpoch(
        (v * 1000).round(),
        isUtc: true,
      ).toIso8601String()
    : null;

/// Anything that looks like a key in Hermes's text, shortened.
String redactSecrets(String text) => text.replaceAllMapped(
  RegExp(r'(sk-|key-|Bearer\s+)[A-Za-z0-9._-]{6,}'),
  (m) => '${m[1]}…',
);
