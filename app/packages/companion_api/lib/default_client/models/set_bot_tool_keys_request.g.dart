// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_bot_tool_keys_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetBotToolKeysRequest _$SetBotToolKeysRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['values', 'allBots'],
    requiredKeys: const ['values'],
    disallowNullValues: const ['values', 'allBots'],
  );
  return SetBotToolKeysRequest(
    values: Map<String, String>.from(json['values'] as Map),
    allBots: json['allBots'] as bool?,
  );
}

Map<String, dynamic> _$SetBotToolKeysRequestToJson(
  SetBotToolKeysRequest instance,
) => <String, dynamic>{'values': instance.values, 'allBots': ?instance.allBots};
