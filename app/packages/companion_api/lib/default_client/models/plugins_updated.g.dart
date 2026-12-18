// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugins_updated.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginsUpdated _$PluginsUpdatedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['results', 'restartRequired'],
    disallowNullValues: const ['results', 'restartRequired'],
  );
  return PluginsUpdated(
    results: (json['results'] as List<dynamic>)
        .map(
          (e) => PluginsUpdatedResultsItem.fromJson(e as Map<String, dynamic>),
        )
        .toList(),
    restartRequired: json['restartRequired'] as bool,
    additionalProperties:
        PluginsUpdated._extras(json, 'additionalProperties') == null
        ? const {}
        : PluginsUpdated._readExtras(
            PluginsUpdated._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PluginsUpdatedToJson(PluginsUpdated instance) =>
    <String, dynamic>{
      'results': instance.results.map((e) => e.toJson()).toList(),
      'restartRequired': instance.restartRequired,
    };
