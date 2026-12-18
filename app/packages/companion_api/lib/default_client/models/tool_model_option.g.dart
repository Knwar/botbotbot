// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tool_model_option.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolModelOption _$ToolModelOptionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'name', 'speed', 'price'],
    disallowNullValues: const ['id', 'name', 'speed', 'price'],
  );
  return ToolModelOption(
    id: json['id'] as String,
    name: json['name'] as String,
    speed: json['speed'] as String,
    price: json['price'] as String,
    additionalProperties:
        ToolModelOption._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolModelOption._readExtras(
            ToolModelOption._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolModelOptionToJson(ToolModelOption instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'speed': instance.speed,
      'price': instance.price,
    };
