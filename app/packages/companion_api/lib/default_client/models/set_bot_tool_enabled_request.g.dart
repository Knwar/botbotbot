// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'set_bot_tool_enabled_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SetBotToolEnabledRequest _$SetBotToolEnabledRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['enabled'],
    requiredKeys: const ['enabled'],
    disallowNullValues: const ['enabled'],
  );
  return SetBotToolEnabledRequest(enabled: json['enabled'] as bool);
}

Map<String, dynamic> _$SetBotToolEnabledRequestToJson(
  SetBotToolEnabledRequest instance,
) => <String, dynamic>{'enabled': instance.enabled};
