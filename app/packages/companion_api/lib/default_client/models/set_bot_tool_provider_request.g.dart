// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_bot_tool_provider_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetBotToolProviderRequest _$SetBotToolProviderRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['provider', 'capability', 'allBots'],
    requiredKeys: const ['provider'],
    disallowNullValues: const ['provider', 'capability', 'allBots'],
  );
  return SetBotToolProviderRequest(
    provider: json['provider'] as String,
    capability: SetBotToolProviderRequest._read_capability(json['capability']),
    allBots: json['allBots'] as bool?,
  );
}

Map<String, dynamic> _$SetBotToolProviderRequestToJson(
  SetBotToolProviderRequest instance,
) => <String, dynamic>{
  'provider': instance.provider,
  'capability': ?SetBotToolProviderRequest._write_capability(
    instance.capability,
  ),
  'allBots': ?instance.allBots,
};
