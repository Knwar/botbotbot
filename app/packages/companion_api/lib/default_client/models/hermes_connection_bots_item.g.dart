// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_connection_bots_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HermesConnectionBotsItem _$HermesConnectionBotsItemFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'ready', 'problem'],
    disallowNullValues: const ['id', 'ready'],
  );
  return HermesConnectionBotsItem(
    id: json['id'] as String,
    ready: json['ready'] as bool,
    problem: json['problem'] as String?,
    additionalProperties:
        HermesConnectionBotsItem._extras(json, 'additionalProperties') == null
        ? const {}
        : HermesConnectionBotsItem._readExtras(
            HermesConnectionBotsItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HermesConnectionBotsItemToJson(
  HermesConnectionBotsItem instance,
) => <String, dynamic>{
  'id': instance.id,
  'ready': instance.ready,
  'problem': instance.problem,
};
