// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'task.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Task {


/// Create a copy of Task
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaskCopyWith<Task> get copyWith => _$TaskCopyWithImpl<Task>(this as Task, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Task;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Task&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.prompt, _this.prompt) || other.prompt == _this.prompt)&&(identical(other.schedule, _this.schedule) || other.schedule == _this.schedule)&&(identical(other.timezone, _this.timezone) || other.timezone == _this.timezone)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.nextRunAt, _this.nextRunAt) || other.nextRunAt == _this.nextRunAt)&&(identical(other.lastRunAt, _this.lastRunAt) || other.lastRunAt == _this.lastRunAt)&&(identical(other.lastStatus, _this.lastStatus) || other.lastStatus == _this.lastStatus)&&(identical(other.lastError, _this.lastError) || other.lastError == _this.lastError)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.modelProvider, _this.modelProvider) || other.modelProvider == _this.modelProvider)&&(identical(other.reportTo, _this.reportTo) || other.reportTo == _this.reportTo)&&(identical(other.notify, _this.notify) || other.notify == _this.notify)&&(identical(other.chatSessionId, _this.chatSessionId) || other.chatSessionId == _this.chatSessionId)&&(identical(other.runCount, _this.runCount) || other.runCount == _this.runCount)&&(identical(other.runningSince, _this.runningSince) || other.runningSince == _this.runningSince)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Task;
  return Object.hashAll([runtimeType,_this.id,_this.botId,_this.name,_this.prompt,_this.schedule,_this.timezone,_this.enabled,_this.state,_this.nextRunAt,_this.lastRunAt,_this.lastStatus,_this.lastError,_this.model,_this.modelProvider,_this.reportTo,_this.notify,_this.chatSessionId,_this.runCount,_this.runningSince,const DeepCollectionEquality().hash(_this.additionalProperties)]);
}

@override
String toString() {
  final _this = this as Task;
  return 'Task(id: ${_this.id}, botId: ${_this.botId}, name: ${_this.name}, prompt: ${_this.prompt}, schedule: ${_this.schedule}, timezone: ${_this.timezone}, enabled: ${_this.enabled}, state: ${_this.state}, nextRunAt: ${_this.nextRunAt}, lastRunAt: ${_this.lastRunAt}, lastStatus: ${_this.lastStatus}, lastError: ${_this.lastError}, model: ${_this.model}, modelProvider: ${_this.modelProvider}, reportTo: ${_this.reportTo}, notify: ${_this.notify}, chatSessionId: ${_this.chatSessionId}, runCount: ${_this.runCount}, runningSince: ${_this.runningSince}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $TaskCopyWith<$Res>  {
  factory $TaskCopyWith(Task value, $Res Function(Task) _then) = _$TaskCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String botId,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String prompt,@JsonKey(required: true, disallowNullValue: true) TaskSchedule schedule,@JsonKey(required: true) String? timezone,@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(required: true, disallowNullValue: true) String state,@JsonKey(required: true, fromJson: Task._read_nextRunAt, toJson: Task._write_nextRunAt) DateTime? nextRunAt,@JsonKey(required: true, fromJson: Task._read_lastRunAt, toJson: Task._write_lastRunAt) DateTime? lastRunAt,@JsonKey(required: true) String? lastStatus,@JsonKey(required: true) String? lastError,@JsonKey(required: true) String? model,@JsonKey(required: true) String? modelProvider,@JsonKey(required: true, disallowNullValue: true, fromJson: Task._read_reportTo, toJson: Task._write_reportTo) TaskReportTo reportTo,@JsonKey(required: true, disallowNullValue: true, fromJson: Task._read_notify, toJson: Task._write_notify) TaskNotify notify,@JsonKey(required: true) String? chatSessionId,@JsonKey(required: true, disallowNullValue: true, fromJson: Task._read_runCount, toJson: Task._write_runCount) int runCount,@JsonKey(required: true, fromJson: Task._read_runningSince, toJson: Task._write_runningSince) DateTime? runningSince,@JsonKey(readValue: Task._extras, fromJson: Task._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$TaskScheduleCopyWith<$Res> get schedule;

}
/// @nodoc
class _$TaskCopyWithImpl<$Res>
    implements $TaskCopyWith<$Res> {
  _$TaskCopyWithImpl(this._self, this._then);

  final Task _self;
  final $Res Function(Task) _then;

/// Create a copy of Task
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? botId = null,Object? name = null,Object? prompt = null,Object? schedule = null,Object? timezone = freezed,Object? enabled = null,Object? state = null,Object? nextRunAt = freezed,Object? lastRunAt = freezed,Object? lastStatus = freezed,Object? lastError = freezed,Object? model = freezed,Object? modelProvider = freezed,Object? reportTo = null,Object? notify = null,Object? chatSessionId = freezed,Object? runCount = null,Object? runningSince = freezed,Object? additionalProperties = null,}) {
  return _then(Task(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,botId: null == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,schedule: null == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as TaskSchedule,timezone: freezed == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String?,enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,nextRunAt: freezed == nextRunAt ? _self.nextRunAt : nextRunAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastRunAt: freezed == lastRunAt ? _self.lastRunAt : lastRunAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastStatus: freezed == lastStatus ? _self.lastStatus : lastStatus // ignore: cast_nullable_to_non_nullable
as String?,lastError: freezed == lastError ? _self.lastError : lastError // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,modelProvider: freezed == modelProvider ? _self.modelProvider : modelProvider // ignore: cast_nullable_to_non_nullable
as String?,reportTo: null == reportTo ? _self.reportTo : reportTo // ignore: cast_nullable_to_non_nullable
as TaskReportTo,notify: null == notify ? _self.notify : notify // ignore: cast_nullable_to_non_nullable
as TaskNotify,chatSessionId: freezed == chatSessionId ? _self.chatSessionId : chatSessionId // ignore: cast_nullable_to_non_nullable
as String?,runCount: null == runCount ? _self.runCount : runCount // ignore: cast_nullable_to_non_nullable
as int,runningSince: freezed == runningSince ? _self.runningSince : runningSince // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of Task
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TaskScheduleCopyWith<$Res> get schedule {
  
  return $TaskScheduleCopyWith<$Res>(_self.schedule, (value) {
    return _then(_self.copyWith(schedule: value));
  });
}
}


/// Adds pattern-matching-related methods to [Task].
extension TaskPatterns on Task {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({required TResult orElse(),}){
final _that = this;
switch (_that) {
case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({required TResult orElse(),}) {final _that = this;
switch (_that) {
case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
  return null;

}
}

}

// dart format on
