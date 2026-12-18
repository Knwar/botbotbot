// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plugins_updated_results_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PluginsUpdatedResultsItem _$PluginsUpdatedResultsItemFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'status', 'detail'],
    disallowNullValues: const ['name', 'status'],
  );
  return PluginsUpdatedResultsItem(
    name: json['name'] as String,
    status: PluginsUpdatedResultsItem._read_status(json['status']),
    detail: json['detail'] as String?,
    additionalProperties:
        PluginsUpdatedResultsItem._extras(json, 'additionalProperties') == null
        ? const {}
        : PluginsUpdatedResultsItem._readExtras(
            PluginsUpdatedResultsItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PluginsUpdatedResultsItemToJson(
  PluginsUpdatedResultsItem instance,
) => <String, dynamic>{
  'name': instance.name,
  'status': ?PluginsUpdatedResultsItem._write_status(instance.status),
  'detail': instance.detail,
};
