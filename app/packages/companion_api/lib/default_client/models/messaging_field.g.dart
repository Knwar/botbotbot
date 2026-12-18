// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging_field.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagingField _$MessagingFieldFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'key',
      'label',
      'description',
      'help',
      'url',
      'required',
      'secret',
      'list',
      'advanced',
      'set',
      'value',
    ],
    disallowNullValues: const [
      'key',
      'label',
      'description',
      'help',
      'required',
      'secret',
      'list',
      'advanced',
      'set',
    ],
  );
  return MessagingField(
    key: json['key'] as String,
    label: json['label'] as String,
    description: json['description'] as String,
    help: json['help'] as String,
    url: json['url'] as String?,
    required2: json['required'] as bool,
    secret: json['secret'] as bool,
    list: json['list'] as bool,
    advanced: json['advanced'] as bool,
    set2: json['set'] as bool,
    value: json['value'] as String?,
    additionalProperties:
        MessagingField._extras(json, 'additionalProperties') == null
        ? const {}
        : MessagingField._readExtras(
            MessagingField._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessagingFieldToJson(MessagingField instance) =>
    <String, dynamic>{
      'key': instance.key,
      'label': instance.label,
      'description': instance.description,
      'help': instance.help,
      'url': instance.url,
      'required': instance.required2,
      'secret': instance.secret,
      'list': instance.list,
      'advanced': instance.advanced,
      'set': instance.set2,
      'value': instance.value,
    };
