// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toolset_switched.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolsetSwitched _$ToolsetSwitchedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['enabled', 'postSetupStarted'],
    disallowNullValues: const ['enabled'],
  );
  return ToolsetSwitched(
    enabled: json['enabled'] as bool,
    postSetupStarted: json['postSetupStarted'] as String?,
    additionalProperties:
        ToolsetSwitched._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolsetSwitched._readExtras(
            ToolsetSwitched._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolsetSwitchedToJson(ToolsetSwitched instance) =>
    <String, dynamic>{
      'enabled': instance.enabled,
      'postSetupStarted': instance.postSetupStarted,
    };
