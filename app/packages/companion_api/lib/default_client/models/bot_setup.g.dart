// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_setup.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotSetup _$BotSetupFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'bot',
      'description',
      'model',
      'toolsets',
      'messageOtherBots',
      'counts',
      'skillsOn',
      'mcpServers',
    ],
    disallowNullValues: const [
      'bot',
      'description',
      'model',
      'toolsets',
      'messageOtherBots',
      'counts',
      'skillsOn',
      'mcpServers',
    ],
  );
  return BotSetup(
    bot: Bot.fromJson(json['bot'] as Map<String, dynamic>),
    description: json['description'] as String,
    model: BotModelInfo.fromJson(json['model'] as Map<String, dynamic>),
    toolsets: (json['toolsets'] as List<dynamic>)
        .map((e) => BotTool.fromJson(e as Map<String, dynamic>))
        .toList(),
    messageOtherBots: json['messageOtherBots'] as bool,
    counts: BotCounts.fromJson(json['counts'] as Map<String, dynamic>),
    skillsOn: BotSetup._read_skillsOn(json['skillsOn']),
    mcpServers: BotSetup._read_mcpServers(json['mcpServers']),
    additionalProperties: BotSetup._extras(json, 'additionalProperties') == null
        ? const {}
        : BotSetup._readExtras(BotSetup._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$BotSetupToJson(BotSetup instance) => <String, dynamic>{
  'bot': instance.bot.toJson(),
  'description': instance.description,
  'model': instance.model.toJson(),
  'toolsets': instance.toolsets.map((e) => e.toJson()).toList(),
  'messageOtherBots': instance.messageOtherBots,
  'counts': instance.counts.toJson(),
  'skillsOn': ?BotSetup._write_skillsOn(instance.skillsOn),
  'mcpServers': ?BotSetup._write_mcpServers(instance.mcpServers),
};
