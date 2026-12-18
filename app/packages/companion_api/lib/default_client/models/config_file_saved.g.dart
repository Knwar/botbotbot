// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_file_saved.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigFileSaved _$ConfigFileSavedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['bot', 'yaml', 'maskedSecrets', 'issues', 'restarted'],
    disallowNullValues: const [
      'bot',
      'yaml',
      'maskedSecrets',
      'issues',
      'restarted',
    ],
  );
  return ConfigFileSaved(
    bot: json['bot'] as String,
    yaml: json['yaml'] as String,
    maskedSecrets: ConfigFileSaved._read_maskedSecrets(json['maskedSecrets']),
    issues: (json['issues'] as List<dynamic>)
        .map((e) => ConfigIssue.fromJson(e as Map<String, dynamic>))
        .toList(),
    restarted: json['restarted'] as bool,
    additionalProperties:
        ConfigFileSaved._extras(json, 'additionalProperties') == null
        ? const {}
        : ConfigFileSaved._readExtras(
            ConfigFileSaved._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ConfigFileSavedToJson(ConfigFileSaved instance) =>
    <String, dynamic>{
      'bot': instance.bot,
      'yaml': instance.yaml,
      'maskedSecrets': ?ConfigFileSaved._write_maskedSecrets(
        instance.maskedSecrets,
      ),
      'issues': instance.issues.map((e) => e.toJson()).toList(),
      'restarted': instance.restarted,
    };
