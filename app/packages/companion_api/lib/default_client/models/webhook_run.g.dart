// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'webhook_run.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WebhookRun _$WebhookRunFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'botId',
      'route',
      'sessionId',
      'title',
      'startedAt',
      'endedAt',
      'preview',
    ],
    disallowNullValues: const ['botId', 'route', 'sessionId', 'startedAt'],
  );
  return WebhookRun(
    botId: json['botId'] as String,
    route: json['route'] as String,
    sessionId: json['sessionId'] as String,
    title: json['title'] as String?,
    startedAt: WebhookRun._read_startedAt(json['startedAt']),
    endedAt: WebhookRun._read_endedAt(json['endedAt']),
    preview: json['preview'] as String?,
    additionalProperties:
        WebhookRun._extras(json, 'additionalProperties') == null
        ? const {}
        : WebhookRun._readExtras(
            WebhookRun._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$WebhookRunToJson(WebhookRun instance) =>
    <String, dynamic>{
      'botId': instance.botId,
      'route': instance.route,
      'sessionId': instance.sessionId,
      'title': instance.title,
      'startedAt': ?WebhookRun._write_startedAt(instance.startedAt),
      'endedAt': WebhookRun._write_endedAt(instance.endedAt),
      'preview': instance.preview,
    };
