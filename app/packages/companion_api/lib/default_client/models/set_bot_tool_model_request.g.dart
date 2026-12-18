// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_bot_tool_model_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetBotToolModelRequest _$SetBotToolModelRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['model', 'allBots'],
    requiredKeys: const ['model'],
    disallowNullValues: const ['model', 'allBots'],
  );
  return SetBotToolModelRequest(
    model: json['model'] as String,
    allBots: json['allBots'] as bool?,
  );
}

Map<String, dynamic> _$SetBotToolModelRequestToJson(
  SetBotToolModelRequest instance,
) => <String, dynamic>{'model': instance.model, 'allBots': ?instance.allBots};
