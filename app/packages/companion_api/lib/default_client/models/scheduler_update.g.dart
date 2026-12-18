// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scheduler_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SchedulerUpdate _$SchedulerUpdateFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    allowedKeys: const ['enabled'],
    requiredKeys: const ['enabled'],
    disallowNullValues: const ['enabled'],
  );
  return SchedulerUpdate(enabled: json['enabled'] as bool);
}

Map<String, dynamic> _$SchedulerUpdateToJson(SchedulerUpdate instance) =>
    <String, dynamic>{'enabled': instance.enabled};
