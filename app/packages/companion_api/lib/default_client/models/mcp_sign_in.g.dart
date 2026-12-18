// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_sign_in.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

McpSignIn _$McpSignInFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'flowId',
      'bot',
      'status',
      'authorizationUrl',
      'error',
    ],
    disallowNullValues: const ['flowId', 'bot', 'status'],
  );
  return McpSignIn(
    flowId: json['flowId'] as String,
    bot: json['bot'] as String,
    status: McpSignIn._read_status(json['status']),
    authorizationUrl: json['authorizationUrl'] as String?,
    error: json['error'] as String?,
    additionalProperties:
        McpSignIn._extras(json, 'additionalProperties') == null
        ? const {}
        : McpSignIn._readExtras(
            McpSignIn._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$McpSignInToJson(McpSignIn instance) => <String, dynamic>{
  'flowId': instance.flowId,
  'bot': instance.bot,
  'status': ?McpSignIn._write_status(instance.status),
  'authorizationUrl': instance.authorizationUrl,
  'error': instance.error,
};
