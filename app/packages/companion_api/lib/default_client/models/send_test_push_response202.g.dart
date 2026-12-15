// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'send_test_push_response202.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SendTestPushResponse202 _$SendTestPushResponse202FromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['msgId'],
    requiredKeys: const ['msgId'],
    disallowNullValues: const ['msgId'],
  );
  return SendTestPushResponse202(msgId: json['msgId'] as String);
}

Map<String, dynamic> _$SendTestPushResponse202ToJson(
  SendTestPushResponse202 instance,
) => <String, dynamic>{'msgId': instance.msgId};
