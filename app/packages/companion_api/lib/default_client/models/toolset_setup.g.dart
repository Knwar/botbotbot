// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toolset_setup.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolsetSetup _$ToolsetSetupFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['running', 'exitCode', 'lines'],
    disallowNullValues: const ['running', 'lines'],
  );
  return ToolsetSetup(
    running: json['running'] as bool,
    exitCode: ToolsetSetup._read_exitCode(json['exitCode']),
    lines: (json['lines'] as List<dynamic>).map((e) => e as String).toList(),
    additionalProperties:
        ToolsetSetup._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolsetSetup._readExtras(
            ToolsetSetup._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolsetSetupToJson(ToolsetSetup instance) =>
    <String, dynamic>{
      'running': instance.running,
      'exitCode': ToolsetSetup._write_exitCode(instance.exitCode),
      'lines': instance.lines,
    };
