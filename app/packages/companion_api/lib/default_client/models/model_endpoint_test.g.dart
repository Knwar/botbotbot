// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_endpoint_test.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelEndpointTest _$ModelEndpointTestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['id', 'baseUrl', 'apiKey', 'apiMode', 'model'],
    requiredKeys: const ['baseUrl'],
    disallowNullValues: const ['id', 'baseUrl', 'apiMode', 'model'],
  );
  return ModelEndpointTest(
    id: json['id'] as String?,
    baseUrl: json['baseUrl'] as String,
    apiKey: json['apiKey'] as String?,
    apiMode: ModelEndpointTest._read_apiMode(json['apiMode']),
    model: json['model'] as String?,
  );
}

Map<String, dynamic> _$ModelEndpointTestToJson(ModelEndpointTest instance) =>
    <String, dynamic>{
      'id': ?instance.id,
      'baseUrl': instance.baseUrl,
      'apiKey': ?instance.apiKey,
      'apiMode': ?ModelEndpointTest._write_apiMode(instance.apiMode),
      'model': ?instance.model,
    };
