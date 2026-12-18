// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'task_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TaskUpdate {


/// Create a copy of TaskUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaskUpdateCopyWith<TaskUpdate> get copyWith => _$TaskUpdateCopyWithImpl<TaskUpdate>(this as TaskUpdate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TaskUpdate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaskUpdate&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.prompt, _this.prompt) || other.prompt == _this.prompt)&&(identical(other.schedule, _this.schedule) || other.schedule == _this.schedule)&&(identical(other.timezone, _this.timezone) || other.timezone == _this.timezone)&&(identical(other.reportTo, _this.reportTo) || other.reportTo == _this.reportTo)&&(identical(other.notify, _this.notify) || other.notify == _this.notify)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.modelProvider, _this.modelProvider) || other.modelProvider == _this.modelProvider)&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.chatSessionId, _this.chatSessionId) || other.chatSessionId == _this.chatSessionId));
}


@override
int get hashCode {
  final _this = this as TaskUpdate;
  return Object.hash(runtimeType,_this.name,_this.prompt,_this.schedule,_this.timezone,_this.reportTo,_this.notify,_this.model,_this.modelProvider,_this.enabled,_this.chatSessionId);
}

@override
String toString() {
  final _this = this as TaskUpdate;
  return 'TaskUpdate(name: ${_this.name}, prompt: ${_this.prompt}, schedule: ${_this.schedule}, timezone: ${_this.timezone}, reportTo: ${_this.reportTo}, notify: ${_this.notify}, model: ${_this.model}, modelProvider: ${_this.modelProvider}, enabled: ${_this.enabled}, chatSessionId: ${_this.chatSessionId})';
}


}

/// @nodoc
abstract mixin class $TaskUpdateCopyWith<$Res>  {
  factory $TaskUpdateCopyWith(TaskUpdate value, $Res Function(TaskUpdate) _then) = _$TaskUpdateCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? name,@JsonKey(disallowNullValue: true, includeIfNull: false) String? prompt,@JsonKey(disallowNullValue: true, includeIfNull: false) String? schedule,@JsonKey(includeIfNull: false) String? timezone,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: TaskUpdate._read_reportTo, toJson: TaskUpdate._write_reportTo) TaskUpdateReportTo? reportTo,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: TaskUpdate._read_notify, toJson: TaskUpdate._write_notify) TaskUpdateNotify? notify,@JsonKey(includeIfNull: false) String? model,@JsonKey(includeIfNull: false) String? modelProvider,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? enabled,@JsonKey(includeIfNull: false) String? chatSessionId
});




}
/// @nodoc
class _$TaskUpdateCopyWithImpl<$Res>
    implements $TaskUpdateCopyWith<$Res> {
  _$TaskUpdateCopyWithImpl(this._self, this._then);

  final TaskUpdate _self;
  final $Res Function(TaskUpdate) _then;

/// Create a copy of TaskUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = freezed,Object? prompt = freezed,Object? schedule = freezed,Object? timezone = freezed,Object? reportTo = freezed,Object? notify = freezed,Object? model = freezed,Object? modelProvider = freezed,Object? enabled = freezed,Object? chatSessionId = freezed,}) {
  return _then(TaskUpdate(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,prompt: freezed == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String?,schedule: freezed == schedule ? _self.schedule : schedule // ignore: cast_nullable_to_non_nullable
as String?,timezone: freezed == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String?,reportTo: freezed == reportTo ? _self.reportTo : reportTo // ignore: cast_nullable_to_non_nullable
as TaskUpdateReportTo?,notify: freezed == notify ? _self.notify : notify // ignore: cast_nullable_to_non_nullable
as TaskUpdateNotify?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,modelProvider: freezed == modelProvider ? _self.modelProvider : modelProvider // ignore: cast_nullable_to_non_nullable
as String?,enabled: freezed == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool?,chatSessionId: freezed == chatSessionId ? _self.chatSessionId : chatSessionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaskUpdate].
extension TaskUpdatePatterns on TaskUpdate {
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
