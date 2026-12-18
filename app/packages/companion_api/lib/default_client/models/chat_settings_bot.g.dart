// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_settings_bot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatSettingsBot _$ChatSettingsBotFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['provider', 'model'],
    disallowNullValues: const ['provider', 'model'],
  );
  return ChatSettingsBot(
    provider: json['provider'] as String,
    model: json['model'] as String,
    additionalProperties:
        ChatSettingsBot._extras(json, 'additionalProperties') == null
        ? const {}
        : ChatSettingsBot._readExtras(
            ChatSettingsBot._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ChatSettingsBotToJson(ChatSettingsBot instance) =>
    <String, dynamic>{'provider': instance.provider, 'model': instance.model};
