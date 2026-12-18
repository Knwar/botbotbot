// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_issue.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigIssue _$ConfigIssueFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['severity', 'message', 'hint'],
    disallowNullValues: const ['severity', 'message'],
  );
  return ConfigIssue(
    severity: json['severity'] as String,
    message: json['message'] as String,
    hint: json['hint'] as String?,
    additionalProperties:
        ConfigIssue._extras(json, 'additionalProperties') == null
        ? const {}
        : ConfigIssue._readExtras(
            ConfigIssue._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ConfigIssueToJson(ConfigIssue instance) =>
    <String, dynamic>{
      'severity': instance.severity,
      'message': instance.message,
      'hint': instance.hint,
    };
