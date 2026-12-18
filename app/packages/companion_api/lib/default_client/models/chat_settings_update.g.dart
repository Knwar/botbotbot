// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_settings_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatSettingsUpdate _$ChatSettingsUpdateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['model', 'provider', 'reasoningEffort'],
    disallowNullValues: const ['model', 'provider', 'reasoningEffort'],
  );
  return ChatSettingsUpdate(
    model: json['model'] as String?,
    provider: json['provider'] as String?,
    reasoningEffort: ChatSettingsUpdate._read_reasoningEffort(
      json['reasoningEffort'],
    ),
  );
}

Map<String, dynamic> _$ChatSettingsUpdateToJson(ChatSettingsUpdate instance) =>
    <String, dynamic>{
      'model': ?instance.model,
      'provider': ?instance.provider,
      'reasoningEffort': ?ChatSettingsUpdate._write_reasoningEffort(
        instance.reasoningEffort,
      ),
    };
