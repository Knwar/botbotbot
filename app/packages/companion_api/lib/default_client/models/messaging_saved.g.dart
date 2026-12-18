// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging_saved.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessagingSaved _$MessagingSavedFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['restartNeeded', 'state', 'detail'],
    disallowNullValues: const ['restartNeeded'],
  );
  return MessagingSaved(
    restartNeeded: json['restartNeeded'] as bool,
    state: json['state'] as String?,
    detail: json['detail'] as String?,
    additionalProperties:
        MessagingSaved._extras(json, 'additionalProperties') == null
        ? const {}
        : MessagingSaved._readExtras(
            MessagingSaved._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessagingSavedToJson(MessagingSaved instance) =>
    <String, dynamic>{
      'restartNeeded': instance.restartNeeded,
      'state': instance.state,
      'detail': instance.detail,
    };
