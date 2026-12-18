// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_field.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemoryField _$MemoryFieldFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'key',
      'label',
      'kind',
      'description',
      'placeholder',
      'required',
      'set',
      'value',
      'url',
      'options',
      'showWhen',
      'minimum',
      'maximum',
    ],
    disallowNullValues: const [
      'key',
      'label',
      'kind',
      'description',
      'placeholder',
      'required',
      'set',
      'options',
      'showWhen',
    ],
  );
  return MemoryField(
    key: json['key'] as String,
    label: json['label'] as String,
    kind: MemoryField._read_kind(json['kind']),
    description: json['description'] as String,
    placeholder: json['placeholder'] as String,
    required2: json['required'] as bool,
    set2: json['set'] as bool,
    value: json['value'] as String?,
    url: json['url'] as String?,
    options: (json['options'] as List<dynamic>)
        .map((e) => MemoryFieldOption.fromJson(e as Map<String, dynamic>))
        .toList(),
    showWhen: (json['showWhen'] as List<dynamic>)
        .map((e) => MemoryFieldCondition.fromJson(e as Map<String, dynamic>))
        .toList(),
    minimum: json['minimum'] as num?,
    maximum: json['maximum'] as num?,
    additionalProperties:
        MemoryField._extras(json, 'additionalProperties') == null
        ? const {}
        : MemoryField._readExtras(
            MemoryField._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MemoryFieldToJson(MemoryField instance) =>
    <String, dynamic>{
      'key': instance.key,
      'label': instance.label,
      'kind': ?MemoryField._write_kind(instance.kind),
      'description': instance.description,
      'placeholder': instance.placeholder,
      'required': instance.required2,
      'set': instance.set2,
      'value': instance.value,
      'url': instance.url,
      'options': instance.options.map((e) => e.toJson()).toList(),
      'showWhen': instance.showWhen.map((e) => e.toJson()).toList(),
      'minimum': instance.minimum,
      'maximum': instance.maximum,
    };
