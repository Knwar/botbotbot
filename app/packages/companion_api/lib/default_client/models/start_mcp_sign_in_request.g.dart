// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'start_mcp_sign_in_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StartMcpSignInRequest _$StartMcpSignInRequestFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    allowedKeys: const ['bot'],
    disallowNullValues: const ['bot'],
  );
  return StartMcpSignInRequest(bot: json['bot'] as String?);
}

Map<String, dynamic> _$StartMcpSignInRequestToJson(
  StartMcpSignInRequest instance,
) => <String, dynamic>{'bot': ?instance.bot};
