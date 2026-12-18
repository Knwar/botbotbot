// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'logs.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Logs _$LogsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['file', 'lines'],
    disallowNullValues: const ['file', 'lines'],
  );
  return Logs(
    file: json['file'] as String,
    lines: (json['lines'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties: Logs._extras(json, 'additionalProperties') == null
        ? const {}
        : Logs._readExtras(Logs._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$LogsToJson(Logs instance) => <String, dynamic>{
  'file': instance.file,
  'lines': instance.lines,
};
