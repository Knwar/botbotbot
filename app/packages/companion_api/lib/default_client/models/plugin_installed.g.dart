// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin_installed.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginInstalled _$PluginInstalledFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'ok',
      'name',
      'enabled',
      'restartRequired',
      'missingEnv',
      'warnings',
      'error',
    ],
    disallowNullValues: const [
      'ok',
      'enabled',
      'restartRequired',
      'missingEnv',
      'warnings',
    ],
  );
  return PluginInstalled(
    ok: json['ok'] as bool,
    name: json['name'] as String?,
    enabled: json['enabled'] as bool,
    restartRequired: json['restartRequired'] as bool,
    missingEnv: (json['missingEnv'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    warnings: (json['warnings'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    error: json['error'] as String?,
    additionalProperties:
        PluginInstalled._extras(json, 'additionalProperties') == null
        ? const {}
        : PluginInstalled._readExtras(
            PluginInstalled._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PluginInstalledToJson(PluginInstalled instance) =>
    <String, dynamic>{
      'ok': instance.ok,
      'name': instance.name,
      'enabled': instance.enabled,
      'restartRequired': instance.restartRequired,
      'missingEnv': instance.missingEnv,
      'warnings': instance.warnings,
      'error': instance.error,
    };
