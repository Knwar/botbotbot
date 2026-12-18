// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_bot_tool_setup_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StartBotToolSetupRequest _$StartBotToolSetupRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['key'],
    requiredKeys: const ['key'],
    disallowNullValues: const ['key'],
  );
  return StartBotToolSetupRequest(key: json['key'] as String);
}

Map<String, dynamic> _$StartBotToolSetupRequestToJson(
  StartBotToolSetupRequest instance,
) => <String, dynamic>{'key': instance.key};
