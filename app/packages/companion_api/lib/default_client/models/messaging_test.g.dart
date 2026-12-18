// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging_test.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagingTest _$MessagingTestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['ok', 'state', 'message', 'posture'],
    disallowNullValues: const ['ok', 'message'],
  );
  return MessagingTest(
    ok: json['ok'] as bool,
    state: json['state'] as String?,
    message: json['message'] as String,
    posture: json['posture'] as String?,
    additionalProperties:
        MessagingTest._extras(json, 'additionalProperties') == null
        ? const {}
        : MessagingTest._readExtras(
            MessagingTest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessagingTestToJson(MessagingTest instance) =>
    <String, dynamic>{
      'ok': instance.ok,
      'state': instance.state,
      'message': instance.message,
      'posture': instance.posture,
    };
