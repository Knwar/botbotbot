// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'config_file_save.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ConfigFileSave _$ConfigFileSaveFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['bot', 'yaml', 'restartGateway'],
    requiredKeys: const ['yaml'],
    disallowNullValues: const ['bot', 'yaml', 'restartGateway'],
  );
  return ConfigFileSave(
    bot: json['bot'] as String?,
    yaml: json['yaml'] as String,
    restartGateway: json['restartGateway'] as bool?,
  );
}

Map<String, dynamic> _$ConfigFileSaveToJson(ConfigFileSave instance) =>
    <String, dynamic>{
      'bot': ?instance.bot,
      'yaml': instance.yaml,
      'restartGateway': ?instance.restartGateway,
    };
