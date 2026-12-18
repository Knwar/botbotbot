// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging_install.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagingInstall _$MessagingInstallFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['ok', 'platforms', 'error'],
    disallowNullValues: const ['ok', 'platforms'],
  );
  return MessagingInstall(
    ok: json['ok'] as bool,
    platforms: (json['platforms'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    error: json['error'] as String?,
    additionalProperties:
        MessagingInstall._extras(json, 'additionalProperties') == null
        ? const {}
        : MessagingInstall._readExtras(
            MessagingInstall._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessagingInstallToJson(MessagingInstall instance) =>
    <String, dynamic>{
      'ok': instance.ok,
      'platforms': instance.platforms,
      'error': instance.error,
    };
