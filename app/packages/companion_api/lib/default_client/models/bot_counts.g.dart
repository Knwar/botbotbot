// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_counts.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotCounts _$BotCountsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['tasks', 'threads', 'memories'],
    disallowNullValues: const ['tasks', 'threads', 'memories'],
  );
  return BotCounts(
    tasks: BotCounts._read_tasks(json['tasks']),
    threads: BotCounts._read_threads(json['threads']),
    memories: BotCounts._read_memories(json['memories']),
    additionalProperties:
        BotCounts._extras(json, 'additionalProperties') == null
        ? const {}
        : BotCounts._readExtras(
            BotCounts._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$BotCountsToJson(BotCounts instance) => <String, dynamic>{
  'tasks': ?BotCounts._write_tasks(instance.tasks),
  'threads': ?BotCounts._write_threads(instance.threads),
  'memories': ?BotCounts._write_memories(instance.memories),
};
