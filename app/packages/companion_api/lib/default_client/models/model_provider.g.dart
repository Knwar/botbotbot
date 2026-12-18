// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_provider.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelProvider _$ModelProviderFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'id',
      'name',
      'kind',
      'status',
      'keyName',
      'models',
      'isDefault',
    ],
    disallowNullValues: const [
      'id',
      'name',
      'kind',
      'status',
      'models',
      'isDefault',
    ],
  );
  return ModelProvider(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: ModelProvider._read_kind(json['kind']),
    status: ModelProvider._read_status(json['status']),
    keyName: json['keyName'] as String?,
    models: (json['models'] as List<dynamic>).map((e) => e as String).toList(),
    isDefault: json['isDefault'] as bool,
    additionalProperties:
        ModelProvider._extras(json, 'additionalProperties') == null
        ? const {}
        : ModelProvider._readExtras(
            ModelProvider._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ModelProviderToJson(ModelProvider instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'kind': ?ModelProvider._write_kind(instance.kind),
      'status': ?ModelProvider._write_status(instance.status),
      'keyName': instance.keyName,
      'models': instance.models,
      'isDefault': instance.isDefault,
    };
