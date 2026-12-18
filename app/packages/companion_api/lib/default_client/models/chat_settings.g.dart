// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChatSettings _$ChatSettingsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'model',
      'provider',
      'reasoningEffort',
      'bot',
      'reasoning',
      'efforts',
    ],
    disallowNullValues: const ['bot', 'reasoning', 'efforts'],
  );
  return ChatSettings(
    model: json['model'] as String?,
    provider: json['provider'] as String?,
    reasoningEffort: json['reasoningEffort'] as String?,
    bot: ChatSettingsBot.fromJson(json['bot'] as Map<String, dynamic>),
    reasoning: json['reasoning'] as bool,
    efforts: (json['efforts'] as List<dynamic>)
        .map((e) => e as String)
        .toList(),
    additionalProperties:
        ChatSettings._extras(json, 'additionalProperties') == null
        ? const {}
        : ChatSettings._readExtras(
            ChatSettings._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$ChatSettingsToJson(ChatSettings instance) =>
    <String, dynamic>{
      'model': instance.model,
      'provider': instance.provider,
      'reasoningEffort': instance.reasoningEffort,
      'bot': instance.bot.toJson(),
      'reasoning': instance.reasoning,
      'efforts': instance.efforts,
    };
