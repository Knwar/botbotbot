// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Models _$ModelsFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'default',
      'scheduled',
      'providers',
      'botsOnOtherModel',
    ],
    disallowNullValues: const [
      'default',
      'scheduled',
      'providers',
      'botsOnOtherModel',
    ],
  );
  return Models(
    default2: DefaultModel.fromJson(json['default'] as Map<String, dynamic>),
    scheduled: ScheduledModel.fromJson(
      json['scheduled'] as Map<String, dynamic>,
    ),
    providers: (json['providers'] as List<dynamic>)
        .map((e) => ModelProvider.fromJson(e as Map<String, dynamic>))
        .toList(),
    botsOnOtherModel: (json['botsOnOtherModel'] as List<dynamic>)
        .map((e) => BotModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties: Models._extras(json, 'additionalProperties') == null
        ? const {}
        : Models._readExtras(Models._extras(json, 'additionalProperties')),
  );
}

Map<String, dynamic> _$ModelsToJson(Models instance) => <String, dynamic>{
  'default': instance.default2.toJson(),
  'scheduled': instance.scheduled.toJson(),
  'providers': instance.providers.map((e) => e.toJson()).toList(),
  'botsOnOtherModel': instance.botsOnOtherModel.map((e) => e.toJson()).toList(),
};
