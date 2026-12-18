// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'scheduler.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Scheduler {


/// Create a copy of Scheduler
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SchedulerCopyWith<Scheduler> get copyWith => _$SchedulerCopyWithImpl<Scheduler>(this as Scheduler, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Scheduler;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Scheduler&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.jobs, _this.jobs) || other.jobs == _this.jobs)&&(identical(other.activeJobs, _this.activeJobs) || other.activeJobs == _this.activeJobs)&&(identical(other.heartbeatAgeSec, _this.heartbeatAgeSec) || other.heartbeatAgeSec == _this.heartbeatAgeSec)&&(identical(other.tickSeconds, _this.tickSeconds) || other.tickSeconds == _this.tickSeconds)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Scheduler;
  return Object.hash(runtimeType,_this.enabled,_this.jobs,_this.activeJobs,_this.heartbeatAgeSec,_this.tickSeconds,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as Scheduler;
  return 'Scheduler(enabled: ${_this.enabled}, jobs: ${_this.jobs}, activeJobs: ${_this.activeJobs}, heartbeatAgeSec: ${_this.heartbeatAgeSec}, tickSeconds: ${_this.tickSeconds}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SchedulerCopyWith<$Res>  {
  factory $SchedulerCopyWith(Scheduler value, $Res Function(Scheduler) _then) = _$SchedulerCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(required: true, disallowNullValue: true, fromJson: Scheduler._read_jobs, toJson: Scheduler._write_jobs) int jobs,@JsonKey(required: true, disallowNullValue: true, fromJson: Scheduler._read_activeJobs, toJson: Scheduler._write_activeJobs) int activeJobs,@JsonKey(required: true) num? heartbeatAgeSec,@JsonKey(required: true, disallowNullValue: true, fromJson: Scheduler._read_tickSeconds, toJson: Scheduler._write_tickSeconds) int tickSeconds,@JsonKey(readValue: Scheduler._extras, fromJson: Scheduler._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SchedulerCopyWithImpl<$Res>
    implements $SchedulerCopyWith<$Res> {
  _$SchedulerCopyWithImpl(this._self, this._then);

  final Scheduler _self;
  final $Res Function(Scheduler) _then;

/// Create a copy of Scheduler
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = null,Object? jobs = null,Object? activeJobs = null,Object? heartbeatAgeSec = freezed,Object? tickSeconds = null,Object? additionalProperties = null,}) {
  return _then(Scheduler(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,jobs: null == jobs ? _self.jobs : jobs // ignore: cast_nullable_to_non_nullable
as int,activeJobs: null == activeJobs ? _self.activeJobs : activeJobs // ignore: cast_nullable_to_non_nullable
as int,heartbeatAgeSec: freezed == heartbeatAgeSec ? _self.heartbeatAgeSec : heartbeatAgeSec // ignore: cast_nullable_to_non_nullable
as num?,tickSeconds: null == tickSeconds ? _self.tickSeconds : tickSeconds // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [Scheduler].
extension SchedulerPatterns on Scheduler {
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
