// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fix_hermes_response200.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FixHermesResponse200 _$FixHermesResponse200FromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['restarting'],
    disallowNullValues: const ['restarting'],
  );
  return FixHermesResponse200(
    restarting: json['restarting'] as bool,
    additionalProperties:
        FixHermesResponse200._extras(json, 'additionalProperties') == null
        ? const {}
        : FixHermesResponse200._readExtras(
            FixHermesResponse200._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$FixHermesResponse200ToJson(
  FixHermesResponse200 instance,
) => <String, dynamic>{'restarting': instance.restarting};
