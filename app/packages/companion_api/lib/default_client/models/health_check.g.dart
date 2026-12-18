// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_check.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HealthCheck _$HealthCheckFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['running', 'checkedAt', 'passed', 'issues'],
    disallowNullValues: const ['running', 'issues'],
  );
  return HealthCheck(
    running: json['running'] as bool,
    checkedAt: HealthCheck._read_checkedAt(json['checkedAt']),
    passed: json['passed'] as bool?,
    issues: (json['issues'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties:
        HealthCheck._extras(json, 'additionalProperties') == null
        ? const {}
        : HealthCheck._readExtras(
            HealthCheck._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HealthCheckToJson(HealthCheck instance) =>
    <String, dynamic>{
      'running': instance.running,
      'checkedAt': HealthCheck._write_checkedAt(instance.checkedAt),
      'passed': instance.passed,
      'issues': instance.issues,
    };
