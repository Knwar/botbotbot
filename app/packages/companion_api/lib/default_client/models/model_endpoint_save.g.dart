// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_endpoint_save.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelEndpointSave _$ModelEndpointSaveFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'id',
      'name',
      'baseUrl',
      'model',
      'models',
      'apiKey',
      'apiMode',
      'makeDefault',
    ],
    requiredKeys: const ['name', 'baseUrl', 'model'],
    disallowNullValues: const [
      'id',
      'name',
      'baseUrl',
      'model',
      'models',
      'apiMode',
      'makeDefault',
    ],
  );
  return ModelEndpointSave(
    id: json['id'] as String?,
    name: json['name'] as String,
    baseUrl: json['baseUrl'] as String,
    model: json['model'] as String,
    models: (json['models'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    apiKey: json['apiKey'] as String?,
    apiMode: ModelEndpointSave._read_apiMode(json['apiMode']),
    makeDefault: json['makeDefault'] as bool?,
  );
}

Map<String, dynamic> _$ModelEndpointSaveToJson(ModelEndpointSave instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'name': instance.name,
      'baseUrl': instance.baseUrl,
      'model': instance.model,
      'models': ?instance.models,
      'apiKey': ?instance.apiKey,
      'apiMode': ?ModelEndpointSave._write_apiMode(instance.apiMode),
      'makeDefault': ?instance.makeDefault,
    };
