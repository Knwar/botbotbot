// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_registration_request_webpush_keys.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PushRegistrationRequestWebpushKeys _$PushRegistrationRequestWebpushKeysFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['p256dh', 'auth'],
    requiredKeys: const ['p256dh', 'auth'],
    disallowNullValues: const ['p256dh', 'auth'],
  );
  return PushRegistrationRequestWebpushKeys(
    p256dh: json['p256dh'] as String,
    auth: json['auth'] as String,
  );
}

Map<String, dynamic> _$PushRegistrationRequestWebpushKeysToJson(
  PushRegistrationRequestWebpushKeys instance,
) => <String, dynamic>{'p256dh': instance.p256dh, 'auth': instance.auth};
