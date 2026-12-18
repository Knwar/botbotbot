// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'restart_required.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RestartRequired _$RestartRequiredFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['restartRequired'],
    disallowNullValues: const ['restartRequired'],
  );
  return RestartRequired(
    restartRequired: json['restartRequired'] as bool,
    additionalProperties:
        RestartRequired._extras(json, 'additionalProperties') == null
        ? const {}
        : RestartRequired._readExtras(
            RestartRequired._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$RestartRequiredToJson(RestartRequired instance) =>
    <String, dynamic>{'restartRequired': instance.restartRequired};
