// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bot_access.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BotAccess _$BotAccessFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['pending', 'approved'],
    disallowNullValues: const ['pending', 'approved'],
  );
  return BotAccess(
    pending: (json['pending'] as List<dynamic>)
        .map((e) => PairingRequest.fromJson(e as Map<String, dynamic>))
        .toList(),
    approved: (json['approved'] as List<dynamic>)
        .map((e) => PairedUser.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        BotAccess._extras(json, 'additionalProperties') == null
        ? const {}
        : BotAccess._readExtras(
            BotAccess._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$BotAccessToJson(BotAccess instance) => <String, dynamic>{
  'pending': instance.pending.map((e) => e.toJson()).toList(),
  'approved': instance.approved.map((e) => e.toJson()).toList(),
};
