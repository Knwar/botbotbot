// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tool_provider.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ToolProvider _$ToolProviderFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'name',
      'badge',
      'tag',
      'active',
      'status',
      'needsSubscription',
      'keys',
      'postSetup',
      'webCapabilities',
    ],
    disallowNullValues: const [
      'name',
      'badge',
      'tag',
      'active',
      'status',
      'needsSubscription',
      'keys',
      'webCapabilities',
    ],
  );
  return ToolProvider(
    name: json['name'] as String,
    badge: json['badge'] as String,
    tag: json['tag'] as String,
    active: json['active'] as bool,
    status: ToolProvider._read_status(json['status']),
    needsSubscription: json['needsSubscription'] as bool,
    keys: (json['keys'] as List<dynamic>)
        .map((e) => ToolProviderKey.fromJson(e as Map<String, dynamic>))
        .toList(),
    postSetup: json['postSetup'] as String?,
    webCapabilities: (json['webCapabilities'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties:
        ToolProvider._extras(json, 'additionalProperties') == null
        ? const {}
        : ToolProvider._readExtras(
            ToolProvider._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ToolProviderToJson(ToolProvider instance) =>
    <String, dynamic>{
      'name': instance.name,
      'badge': instance.badge,
      'tag': instance.tag,
      'active': instance.active,
      'status': ?ToolProvider._write_status(instance.status),
      'needsSubscription': instance.needsSubscription,
      'keys': instance.keys.map((e) => e.toJson()).toList(),
      'postSetup': instance.postSetup,
      'webCapabilities': instance.webCapabilities,
    };
