// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_endpoint_test_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ModelEndpointTestResult _$ModelEndpointTestResultFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'ok',
      'reachable',
      'problem',
      'message',
      'models',
      'baseUrl',
    ],
    disallowNullValues: const ['ok', 'reachable', 'models', 'baseUrl'],
  );
  return ModelEndpointTestResult(
    ok: json['ok'] as bool,
    reachable: json['reachable'] as bool,
    problem: ModelEndpointTestResult._read_problem(json['problem']),
    message: json['message'] as String?,
    models: (json['models'] as List<dynamic>).map((e) => e as String).toList(),
    baseUrl: json['baseUrl'] as String,
    additionalProperties:
        ModelEndpointTestResult._extras(json, 'additionalProperties') == null
        ? const {}
        : ModelEndpointTestResult._readExtras(
            ModelEndpointTestResult._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ModelEndpointTestResultToJson(
  ModelEndpointTestResult instance,
) => <String, dynamic>{
  'ok': instance.ok,
  'reachable': instance.reachable,
  'problem': ModelEndpointTestResult._write_problem(instance.problem),
  'message': instance.message,
  'models': instance.models,
  'baseUrl': instance.baseUrl,
};
