// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'task_schedule.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TaskSchedule {


/// Create a copy of TaskSchedule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaskScheduleCopyWith<TaskSchedule> get copyWith => _$TaskScheduleCopyWithImpl<TaskSchedule>(this as TaskSchedule, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TaskSchedule;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaskSchedule&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.display, _this.display) || other.display == _this.display)&&(identical(other.expr, _this.expr) || other.expr == _this.expr)&&(identical(other.minutes, _this.minutes) || other.minutes == _this.minutes)&&(identical(other.runAt, _this.runAt) || other.runAt == _this.runAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as TaskSchedule;
  return Object.hash(runtimeType,_this.kind,_this.display,_this.expr,_this.minutes,_this.runAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as TaskSchedule;
  return 'TaskSchedule(kind: ${_this.kind}, display: ${_this.display}, expr: ${_this.expr}, minutes: ${_this.minutes}, runAt: ${_this.runAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $TaskScheduleCopyWith<$Res>  {
  factory $TaskScheduleCopyWith(TaskSchedule value, $Res Function(TaskSchedule) _then) = _$TaskScheduleCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: TaskSchedule._read_kind, toJson: TaskSchedule._write_kind) TaskScheduleKind kind,@JsonKey(required: true, disallowNullValue: true) String display,@JsonKey(required: true) String? expr,@JsonKey(required: true) num? minutes,@JsonKey(required: true, fromJson: TaskSchedule._read_runAt, toJson: TaskSchedule._write_runAt) DateTime? runAt,@JsonKey(readValue: TaskSchedule._extras, fromJson: TaskSchedule._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$TaskScheduleCopyWithImpl<$Res>
    implements $TaskScheduleCopyWith<$Res> {
  _$TaskScheduleCopyWithImpl(this._self, this._then);

  final TaskSchedule _self;
  final $Res Function(TaskSchedule) _then;

/// Create a copy of TaskSchedule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? display = null,Object? expr = freezed,Object? minutes = freezed,Object? runAt = freezed,Object? additionalProperties = null,}) {
  return _then(TaskSchedule(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TaskScheduleKind,display: null == display ? _self.display : display // ignore: cast_nullable_to_non_nullable
as String,expr: freezed == expr ? _self.expr : expr // ignore: cast_nullable_to_non_nullable
as String?,minutes: freezed == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as num?,runAt: freezed == runAt ? _self.runAt : runAt // ignore: cast_nullable_to_non_nullable
as DateTime?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [TaskSchedule].
extension TaskSchedulePatterns on TaskSchedule {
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
