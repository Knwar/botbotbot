// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'activity_recent.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ActivityRecent {


/// Create a copy of ActivityRecent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActivityRecentCopyWith<ActivityRecent> get copyWith => _$ActivityRecentCopyWithImpl<ActivityRecent>(this as ActivityRecent, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ActivityRecent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActivityRecent&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.taskId, _this.taskId) || other.taskId == _this.taskId)&&(identical(other.botId, _this.botId) || other.botId == _this.botId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.endedAt, _this.endedAt) || other.endedAt == _this.endedAt)&&(identical(other.durationSec, _this.durationSec) || other.durationSec == _this.durationSec)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.error, _this.error) || other.error == _this.error)&&(identical(other.name, _this.name) || other.name == _this.name)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ActivityRecent;
  return Object.hash(runtimeType,_this.sessionId,_this.taskId,_this.botId,_this.status,_this.startedAt,_this.endedAt,_this.durationSec,_this.summary,_this.error,_this.name,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ActivityRecent;
  return 'ActivityRecent(sessionId: ${_this.sessionId}, taskId: ${_this.taskId}, botId: ${_this.botId}, status: ${_this.status}, startedAt: ${_this.startedAt}, endedAt: ${_this.endedAt}, durationSec: ${_this.durationSec}, summary: ${_this.summary}, error: ${_this.error}, name: ${_this.name}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ActivityRecentCopyWith<$Res>  {
  factory $ActivityRecentCopyWith(ActivityRecent value, $Res Function(ActivityRecent) _then) = _$ActivityRecentCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String sessionId,@JsonKey(required: true, disallowNullValue: true) String taskId,@JsonKey(required: true, disallowNullValue: true) String botId,@JsonKey(required: true, disallowNullValue: true, fromJson: ActivityRecent._read_status, toJson: ActivityRecent._write_status) ActivityRecentStatus status,@JsonKey(required: true, disallowNullValue: true, fromJson: ActivityRecent._read_startedAt, toJson: ActivityRecent._write_startedAt) DateTime startedAt,@JsonKey(required: true, fromJson: ActivityRecent._read_endedAt, toJson: ActivityRecent._write_endedAt) DateTime? endedAt,@JsonKey(required: true, fromJson: ActivityRecent._read_durationSec, toJson: ActivityRecent._write_durationSec) int? durationSec,@JsonKey(required: true) String? summary,@JsonKey(required: true) String? error,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(readValue: ActivityRecent._extras, fromJson: ActivityRecent._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ActivityRecentCopyWithImpl<$Res>
    implements $ActivityRecentCopyWith<$Res> {
  _$ActivityRecentCopyWithImpl(this._self, this._then);

  final ActivityRecent _self;
  final $Res Function(ActivityRecent) _then;

/// Create a copy of ActivityRecent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? taskId = null,Object? botId = null,Object? status = null,Object? startedAt = null,Object? endedAt = freezed,Object? durationSec = freezed,Object? summary = freezed,Object? error = freezed,Object? name = null,Object? additionalProperties = null,}) {
  return _then(ActivityRecent(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,botId: null == botId ? _self.botId : botId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ActivityRecentStatus,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,endedAt: freezed == endedAt ? _self.endedAt : endedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,durationSec: freezed == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ActivityRecent].
extension ActivityRecentPatterns on ActivityRecent {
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
