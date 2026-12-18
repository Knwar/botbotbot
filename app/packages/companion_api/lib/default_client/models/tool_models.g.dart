// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tool_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolModels _$ToolModelsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['current', 'default', 'options'],
    disallowNullValues: const ['options'],
  );
  return ToolModels(
    current: json['current'] as String?,
    default2: json['default'] as String?,
    options: (json['options'] as List<dynamic>)
        .map((e) => ToolModelOption.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        ToolModels._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolModels._readExtras(
            ToolModels._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolModelsToJson(ToolModels instance) =>
    <String, dynamic>{
      'current': instance.current,
      'default': instance.default2,
      'options': instance.options.map((e) => e.toJson()).toList(),
    };
