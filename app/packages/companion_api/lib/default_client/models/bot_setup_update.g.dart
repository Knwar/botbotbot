// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_setup_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotSetupUpdate _$BotSetupUpdateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const [
      'description',
      'model',
      'modelProvider',
      'toolsets',
      'messageOtherBots',
    ],
    disallowNullValues: const ['description', 'toolsets', 'messageOtherBots'],
  );
  return BotSetupUpdate(
    description: json['description'] as String?,
    model: json['model'] as String?,
    modelProvider: json['modelProvider'] as String?,
    toolsets: BotSetupUpdate._read_toolsets(json['toolsets']),
    messageOtherBots: json['messageOtherBots'] as bool?,
  );
}

Map<String, dynamic> _$BotSetupUpdateToJson(BotSetupUpdate instance) =>
    <String, dynamic>{
      'description': ?instance.description,
      'model': ?instance.model,
      'modelProvider': ?instance.modelProvider,
      'toolsets': ?BotSetupUpdate._write_toolsets(instance.toolsets),
      'messageOtherBots': ?instance.messageOtherBots,
    };
