// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'activity_running.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ActivityRunning {


/// Create a copy of ActivityRunning
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityRunningCopyWith<ActivityRunning> get copyWith => _$ActivityRunningCopyWithImpl<ActivityRunning>(this as ActivityRunning, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ActivityRunning;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivityRunning&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.taskId, _this.taskId) || other.taskId == _this.taskId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.step, _this.step) || other.step == _this.step)&&(identical(other.steps, _this.steps) || other.steps == _this.steps)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ActivityRunning;
  return Object.hash(runtimeType,_this.botId,_this.taskId,_this.name,_this.startedAt,_this.sessionId,_this.step,_this.steps,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ActivityRunning;
  return 'ActivityRunning(botId: ${_this.botId}, taskId: ${_this.taskId}, name: ${_this.name}, startedAt: ${_this.startedAt}, sessionId: ${_this.sessionId}, step: ${_this.step}, steps: ${_this.steps}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ActivityRunningCopyWith<$Res>  {
  factory $ActivityRunningCopyWith(ActivityRunning value, $Res Function(ActivityRunning) _then) = _$ActivityRunningCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String botId,@JsonKey(required: true, disallowNullValue: true) String taskId,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, fromJson: ActivityRunning._read_startedAt, toJson: ActivityRunning._write_startedAt) DateTime? startedAt,@JsonKey(required: true) String? sessionId,@JsonKey(required: true, fromJson: ActivityRunning._read_step, toJson: ActivityRunning._write_step) int? step,@JsonKey(required: true, fromJson: ActivityRunning._read_steps, toJson: ActivityRunning._write_steps) int? steps,@JsonKey(readValue: ActivityRunning._extras, fromJson: ActivityRunning._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ActivityRunningCopyWithImpl<$Res>
    implements $ActivityRunningCopyWith<$Res> {
  _$ActivityRunningCopyWithImpl(this._self, this._then);

  final ActivityRunning _self;
  final $Res Function(ActivityRunning) _then;

/// Create a copy of ActivityRunning
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? botId = null,Object? taskId = null,Object? name = null,Object? startedAt = freezed,Object? sessionId = freezed,Object? step = freezed,Object? steps = freezed,Object? additionalProperties = null,}) {
  return _then(ActivityRunning(
botId: null == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String,taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,step: freezed == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int?,steps: freezed == steps ? _self.steps : steps // ignore: cast_nullable_to_non_nullable
as int?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivityRunning].
extension ActivityRunningPatterns on ActivityRunning {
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
