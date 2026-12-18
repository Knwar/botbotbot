// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_revision.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigRevision _$ConfigRevisionFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['id', 'bot', 'yaml', 'savedAt'],
    disallowNullValues: const ['id', 'bot', 'yaml', 'savedAt'],
  );
  return ConfigRevision(
    id: ConfigRevision._read_id(json['id']),
    bot: json['bot'] as String,
    yaml: json['yaml'] as String,
    savedAt: ConfigRevision._read_savedAt(json['savedAt']),
    additionalProperties:
        ConfigRevision._extras(json, 'additionalProperties') == null
        ? const {}
        : ConfigRevision._readExtras(
            ConfigRevision._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ConfigRevisionToJson(ConfigRevision instance) =>
    <String, dynamic>{
      'id': ?ConfigRevision._write_id(instance.id),
      'bot': instance.bot,
      'yaml': instance.yaml,
      'savedAt': ?ConfigRevision._write_savedAt(instance.savedAt),
    };
