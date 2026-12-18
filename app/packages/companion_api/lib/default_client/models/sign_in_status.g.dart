// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sign_in_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SignInStatus _$SignInStatusFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['status', 'error'],
    disallowNullValues: const ['status'],
  );
  return SignInStatus(
    status: SignInStatus._read_status(json['status']),
    error: json['error'] as String?,
    additionalProperties:
        SignInStatus._extras(json, 'additionalProperties') == null
        ? const {}
        : SignInStatus._readExtras(
            SignInStatus._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SignInStatusToJson(SignInStatus instance) =>
    <String, dynamic>{
      'status': ?SignInStatus._write_status(instance.status),
      'error': instance.error,
    };
