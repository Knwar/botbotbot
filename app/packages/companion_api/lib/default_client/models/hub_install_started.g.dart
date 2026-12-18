// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hub_install_started.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HubInstallStarted _$HubInstallStartedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['started'],
    disallowNullValues: const ['started'],
  );
  return HubInstallStarted(
    started: (json['started'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties:
        HubInstallStarted._extras(json, 'additionalProperties') == null
        ? const {}
        : HubInstallStarted._readExtras(
            HubInstallStarted._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$HubInstallStartedToJson(HubInstallStarted instance) =>
    <String, dynamic>{'started': instance.started};
