// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_revision_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigRevisionInfo _$ConfigRevisionInfoFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'savedAt', 'size'],
    disallowNullValues: const ['id', 'savedAt', 'size'],
  );
  return ConfigRevisionInfo(
    id: ConfigRevisionInfo._read_id(json['id']),
    savedAt: ConfigRevisionInfo._read_savedAt(json['savedAt']),
    size: ConfigRevisionInfo._read_size(json['size']),
    additionalProperties:
        ConfigRevisionInfo._extras(json, 'additionalProperties') == null
        ? const {}
        : ConfigRevisionInfo._readExtras(
            ConfigRevisionInfo._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ConfigRevisionInfoToJson(ConfigRevisionInfo instance) =>
    <String, dynamic>{
      'id': ?ConfigRevisionInfo._write_id(instance.id),
      'savedAt': ?ConfigRevisionInfo._write_savedAt(instance.savedAt),
      'size': ?ConfigRevisionInfo._write_size(instance.size),
    };
