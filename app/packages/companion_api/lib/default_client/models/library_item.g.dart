// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LibraryItem _$LibraryItemFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'botId',
      'path',
      'name',
      'kind',
      'mimeType',
      'size',
      'modifiedAt',
      'at',
      'sessionId',
      'sessionTitle',
      'origin',
      'tooLarge',
    ],
    disallowNullValues: const [
      'botId',
      'path',
      'name',
      'kind',
      'mimeType',
      'size',
      'modifiedAt',
      'at',
      'origin',
      'tooLarge',
    ],
  );
  return LibraryItem(
    botId: json['botId'] as String,
    path: json['path'] as String,
    name: json['name'] as String,
    kind: LibraryItem._read_kind(json['kind']),
    mimeType: json['mimeType'] as String,
    size: LibraryItem._read_size(json['size']),
    modifiedAt: LibraryItem._read_modifiedAt(json['modifiedAt']),
    at: LibraryItem._read_at(json['at']),
    sessionId: json['sessionId'] as String?,
    sessionTitle: json['sessionTitle'] as String?,
    origin: LibraryItem._read_origin(json['origin']),
    tooLarge: json['tooLarge'] as bool,
    additionalProperties:
        LibraryItem._extras(json, 'additionalProperties') == null
        ? const {}
        : LibraryItem._readExtras(
            LibraryItem._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LibraryItemToJson(LibraryItem instance) =>
    <String, dynamic>{
      'botId': instance.botId,
      'path': instance.path,
      'name': instance.name,
      'kind': ?LibraryItem._write_kind(instance.kind),
      'mimeType': instance.mimeType,
      'size': ?LibraryItem._write_size(instance.size),
      'modifiedAt': ?LibraryItem._write_modifiedAt(instance.modifiedAt),
      'at': ?LibraryItem._write_at(instance.at),
      'sessionId': instance.sessionId,
      'sessionTitle': instance.sessionTitle,
      'origin': ?LibraryItem._write_origin(instance.origin),
      'tooLarge': instance.tooLarge,
    };
