/// Small readers for Hermes's loosely typed JSON, shared by the task, room
/// and push handlers.
library;

String? str(Object? v) => v is String && v.isNotEmpty ? v : null;

num? number(Object? v) => v is num ? v : null;

int? integer(Object? v) => v is int
    ? v
    : v is num
    ? v.toInt()
    : null;

Map<String, Object?> obj(Object? v) =>
    v is Map ? v.cast<String, Object?>() : const <String, Object?>{};

List<Map<String, Object?>> objs(Object? v) => [
  if (v is List)
    for (final e in v)
      if (e is Map) e.cast<String, Object?>(),
];

/// A time Hermes gives as an ISO string or epoch seconds, as an instant.
DateTime? timeOf(Object? v) {
  if (v is num) {
    return DateTime.fromMillisecondsSinceEpoch((v * 1000).round(), isUtc: true);
  }
  if (v is String && v.isNotEmpty) return DateTime.tryParse(v)?.toUtc();
  return null;
}

/// [timeOf] as the contract's `date-time` string.
String? isoOf(Object? v) => timeOf(v)?.toIso8601String();
