// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging_catalog_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagingCatalogEntry _$MessagingCatalogEntryFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'title', 'summary', 'badge', 'blockedReason'],
    disallowNullValues: const ['name', 'title', 'summary'],
  );
  return MessagingCatalogEntry(
    name: json['name'] as String,
    title: json['title'] as String,
    summary: json['summary'] as String,
    badge: json['badge'] as String?,
    blockedReason: json['blockedReason'] as String?,
    additionalProperties:
        MessagingCatalogEntry._extras(json, 'additionalProperties') == null
        ? const {}
        : MessagingCatalogEntry._readExtras(
            MessagingCatalogEntry._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessagingCatalogEntryToJson(
  MessagingCatalogEntry instance,
) => <String, dynamic>{
  'name': instance.name,
  'title': instance.title,
  'summary': instance.summary,
  'badge': instance.badge,
  'blockedReason': instance.blockedReason,
};
