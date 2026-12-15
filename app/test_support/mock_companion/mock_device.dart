/// A device the mock knows (`GET /devices`).
class MockDevice {
  MockDevice(this.id, this.name, this.platform, this.token);

  final String id;
  final String name;
  final String platform;
  final String token;
  final createdAt = DateTime.now().toUtc();
  DateTime? revokedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'platform': platform,
    'scopes': ['chat', 'approve'],
    'createdAt': createdAt.toIso8601String(),
    'lastSeenAt': null,
    'rotatedAt': null,
    'revokedAt': revokedAt?.toIso8601String(),
  };
}
