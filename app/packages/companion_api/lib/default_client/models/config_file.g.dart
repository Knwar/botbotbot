// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_file.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigFile _$ConfigFileFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['bot', 'yaml', 'maskedSecrets', 'issues'],
    disallowNullValues: const ['bot', 'yaml', 'maskedSecrets', 'issues'],
  );
  return ConfigFile(
    bot: json['bot'] as String,
    yaml: json['yaml'] as String,
    maskedSecrets: ConfigFile._read_maskedSecrets(json['maskedSecrets']),
    issues: (json['issues'] as List<dynamic>)
        .map((e) => ConfigIssue.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        ConfigFile._extras(json, 'additionalProperties') == null
        ? const {}
        : ConfigFile._readExtras(
            ConfigFile._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ConfigFileToJson(ConfigFile instance) =>
    <String, dynamic>{
      'bot': instance.bot,
      'yaml': instance.yaml,
      'maskedSecrets': ?ConfigFile._write_maskedSecrets(instance.maskedSecrets),
      'issues': instance.issues.map((e) => e.toJson()).toList(),
    };
