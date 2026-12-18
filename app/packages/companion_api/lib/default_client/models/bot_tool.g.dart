// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_tool.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotTool _$BotToolFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'label', 'enabled'],
    disallowNullValues: const ['name', 'label', 'enabled'],
  );
  return BotTool(
    name: json['name'] as String,
    label: json['label'] as String,
    enabled: json['enabled'] as bool,
    additionalProperties: BotTool._extras(json, 'additionalProperties') == null
        ? const {}
        : BotTool._readExtras(BotTool._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$BotToolToJson(BotTool instance) => <String, dynamic>{
  'name': instance.name,
  'label': instance.label,
  'enabled': instance.enabled,
};
