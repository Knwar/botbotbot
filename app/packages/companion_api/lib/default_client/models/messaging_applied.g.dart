// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging_applied.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagingApplied _$MessagingAppliedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['restartNeeded', 'botUsername'],
    disallowNullValues: const ['restartNeeded'],
  );
  return MessagingApplied(
    restartNeeded: json['restartNeeded'] as bool,
    botUsername: json['botUsername'] as String?,
    additionalProperties:
        MessagingApplied._extras(json, 'additionalProperties') == null
        ? const {}
        : MessagingApplied._readExtras(
            MessagingApplied._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessagingAppliedToJson(MessagingApplied instance) =>
    <String, dynamic>{
      'restartNeeded': instance.restartNeeded,
      'botUsername': instance.botUsername,
    };
