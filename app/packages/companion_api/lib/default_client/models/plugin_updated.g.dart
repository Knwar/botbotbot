// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugin_updated.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginUpdated _$PluginUpdatedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['status', 'restartRequired', 'error'],
    disallowNullValues: const ['status', 'restartRequired'],
  );
  return PluginUpdated(
    status: PluginUpdated._read_status(json['status']),
    restartRequired: json['restartRequired'] as bool,
    error: json['error'] as String?,
    additionalProperties:
        PluginUpdated._extras(json, 'additionalProperties') == null
        ? const {}
        : PluginUpdated._readExtras(
            PluginUpdated._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PluginUpdatedToJson(PluginUpdated instance) =>
    <String, dynamic>{
      'status': ?PluginUpdated._write_status(instance.status),
      'restartRequired': instance.restartRequired,
      'error': instance.error,
    };
