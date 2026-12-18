// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_content_part_image_url.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatContentPartImageUrl _$ChatContentPartImageUrlFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const ['url'],
    disallowNullValues: const ['url', 'detail'],
  );
  return ChatContentPartImageUrl(
    url: json['url'] as String,
    detail: json['detail'] as String?,
    additionalProperties:
        ChatContentPartImageUrl._extras(json, 'additionalProperties') == null
        ? const {}
        : ChatContentPartImageUrl._readExtras(
            ChatContentPartImageUrl._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ChatContentPartImageUrlToJson(
  ChatContentPartImageUrl instance,
) => <String, dynamic>{'url': instance.url, 'detail': ?instance.detail};
