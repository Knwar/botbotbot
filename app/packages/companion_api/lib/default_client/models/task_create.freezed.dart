// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'task_create.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TaskCreate {


/// Create a copy of TaskCreate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaskCreateCopyWith<TaskCreate> get copyWith => _$TaskCreateCopyWithImpl<TaskCreate>(this as TaskCreate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TaskCreate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaskCreate&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.prompt, _this.prompt) || other.prompt == _this.prompt)&&(identical(other.schedule, _this.schedule) || other.schedule == _this.schedule)&&(identical(other.timezone, _this.timezone) || other.timezone == _this.timezone)&&(identical(other.reportTo, _this.reportTo) || other.reportTo == _this.reportTo)&&(identical(other.notify, _this.notify) || other.notify == _this.notify)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.modelProvider, _this.modelProvider) || other.modelProvider == _this.modelProvider)&&(identical(other.runNow, _this.runNow) || other.runNow == _this.runNow));
}


@override
int get hashCode {
  final _this = this as TaskCreate;
  return Object.hash(runtimeType,_this.name,_this.prompt,_this.schedule,_this.timezone,_this.reportTo,_this.notify,_this.model,_this.modelProvider,_this.runNow);
}

@override
String toString() {
  final _this = this as TaskCreate;
  return 'TaskCreate(name: ${_this.name}, prompt: ${_this.prompt}, schedule: ${_this.schedule}, timezone: ${_this.timezone}, reportTo: ${_this.reportTo}, notify: ${_this.notify}, model: ${_this.model}, modelProvider: ${_this.modelProvider}, runNow: ${_this.runNow})';
}


}

/// @nodoc
abstract mixin class $TaskCreateCopyWith<$Res>  {
  factory $TaskCreateCopyWith(TaskCreate value, $Res Function(TaskCreate) _then) = _$TaskCreateCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String prompt,@JsonKey(required: true, disallowNullValue: true) String schedule,@JsonKey(includeIfNull: false) String? timezone,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: TaskCreate._read_reportTo, toJson: TaskCreate._write_reportTo) TaskCreateReportTo? reportTo,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: TaskCreate._read_notify, toJson: TaskCreate._write_notify) TaskCreateNotify? notify,@JsonKey(includeIfNull: false) String? model,@JsonKey(includeIfNull: false) String? modelProvider,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? runNow
});




}
/// @nodoc
class _$TaskCreateCopyWithImpl<$Res>
    implements $TaskCreateCopyWith<$Res> {
  _$TaskCreateCopyWithImpl(this._self, this._then);

  final TaskCreate _self;
  final $Res Function(TaskCreate) _then;

/// Create a copy of TaskCreate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? prompt = null,Object? schedule = null,Object? timezone = freezed,Object? reportTo = freezed,Object? notify = freezed,Object? model = freezed,Object? modelProvider = freezed,Object? runNow = freezed,}) {
  return _then(TaskCreate(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,schedule: null == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as String,timezone: freezed == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String?,reportTo: freezed == reportTo ? _self.reportTo : reportTo // ignore: cast_nullable_to_non_nullable
as TaskCreateReportTo?,notify: freezed == notify ? _self.notify : notify // ignore: cast_nullable_to_non_nullable
as TaskCreateNotify?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,modelProvider: freezed == modelProvider ? _self.modelProvider : modelProvider // ignore: cast_nullable_to_non_nullable
as String?,runNow: freezed == runNow ? _self.runNow : runNow // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaskCreate].
extension TaskCreatePatterns on TaskCreate {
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
