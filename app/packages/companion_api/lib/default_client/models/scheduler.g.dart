// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scheduler.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Scheduler _$SchedulerFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'enabled',
      'jobs',
      'activeJobs',
      'heartbeatAgeSec',
      'tickSeconds',
    ],
    disallowNullValues: const ['enabled', 'jobs', 'activeJobs', 'tickSeconds'],
  );
  return Scheduler(
    enabled: json['enabled'] as bool,
    jobs: Scheduler._read_jobs(json['jobs']),
    activeJobs: Scheduler._read_activeJobs(json['activeJobs']),
    heartbeatAgeSec: json['heartbeatAgeSec'] as num?,
    tickSeconds: Scheduler._read_tickSeconds(json['tickSeconds']),
    additionalProperties:
        Scheduler._extras(json, 'additionalProperties') == null
        ? const {}
        : Scheduler._readExtras(
            Scheduler._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SchedulerToJson(Scheduler instance) => <String, dynamic>{
  'enabled': instance.enabled,
  'jobs': ?Scheduler._write_jobs(instance.jobs),
  'activeJobs': ?Scheduler._write_activeJobs(instance.activeJobs),
  'heartbeatAgeSec': instance.heartbeatAgeSec,
  'tickSeconds': ?Scheduler._write_tickSeconds(instance.tickSeconds),
};
