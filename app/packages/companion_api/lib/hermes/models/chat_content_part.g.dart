// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_content_part.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatContentPart _$ChatContentPartFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['type'],
    disallowNullValues: const ['type', 'text', 'image_url'],
  );
  return ChatContentPart(
    type: ChatContentPart._read_type(json['type']),
    text: json['text'] as String?,
    imageUrl: json['image_url'] == null
        ? null
        : ChatContentPartImageUrl.fromJson(
            json['image_url'] as Map<String, dynamic>,
          ),
    additionalProperties:
        ChatContentPart._extras(json, 'additionalProperties') == null
        ? const {}
        : ChatContentPart._readExtras(
            ChatContentPart._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ChatContentPartToJson(ChatContentPart instance) =>
    <String, dynamic>{
      'type': ?ChatContentPart._write_type(instance.type),
      'text': ?instance.text,
      'image_url': ?instance.imageUrl?.toJson(),
    };
