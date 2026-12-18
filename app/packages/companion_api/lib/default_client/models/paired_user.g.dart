// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'paired_user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PairedUser _$PairedUserFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['platform', 'userId', 'userName', 'approvedAt'],
    disallowNullValues: const ['platform', 'userId'],
  );
  return PairedUser(
    platform: json['platform'] as String,
    userId: json['userId'] as String,
    userName: json['userName'] as String?,
    approvedAt: PairedUser._read_approvedAt(json['approvedAt']),
    additionalProperties:
        PairedUser._extras(json, 'additionalProperties') == null
        ? const {}
        : PairedUser._readExtras(
            PairedUser._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$PairedUserToJson(PairedUser instance) =>
    <String, dynamic>{
      'platform': instance.platform,
      'userId': instance.userId,
      'userName': instance.userName,
      'approvedAt': PairedUser._write_approvedAt(instance.approvedAt),
    };
