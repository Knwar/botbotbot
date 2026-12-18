// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'install_plugin_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InstallPluginRequest _$InstallPluginRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['catalogName', 'identifier'],
    disallowNullValues: const ['catalogName', 'identifier'],
  );
  return InstallPluginRequest(
    catalogName: json['catalogName'] as String?,
    identifier: json['identifier'] as String?,
  );
}

Map<String, dynamic> _$InstallPluginRequestToJson(
  InstallPluginRequest instance,
) => <String, dynamic>{
  'catalogName': ?instance.catalogName,
  'identifier': ?instance.identifier,
};
