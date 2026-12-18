// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_endpoint.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelEndpoint _$ModelEndpointFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'baseUrl',
      'model',
      'models',
      'apiMode',
      'hasApiKey',
      'isDefault',
      'editable',
      'bots',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'baseUrl',
      'model',
      'models',
      'apiMode',
      'hasApiKey',
      'isDefault',
      'editable',
      'bots',
    ],
  );
  return ModelEndpoint(
    id: json['id'] as String,
    name: json['name'] as String,
    baseUrl: json['baseUrl'] as String,
    model: json['model'] as String,
    models: (json['models'] as List<dynamic>).map((e) => e as String).toList(),
    apiMode: ModelEndpoint._read_apiMode(json['apiMode']),
    hasApiKey: json['hasApiKey'] as bool,
    isDefault: json['isDefault'] as bool,
    editable: json['editable'] as bool,
    bots: (json['bots'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties:
        ModelEndpoint._extras(json, 'additionalProperties') == null
        ? const {}
        : ModelEndpoint._readExtras(
            ModelEndpoint._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ModelEndpointToJson(ModelEndpoint instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'baseUrl': instance.baseUrl,
      'model': instance.model,
      'models': instance.models,
      'apiMode': ?ModelEndpoint._write_apiMode(instance.apiMode),
      'hasApiKey': instance.hasApiKey,
      'isDefault': instance.isDefault,
      'editable': instance.editable,
      'bots': instance.bots,
    };
