// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_settings_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ChatSettingsUpdate {


/// Create a copy of ChatSettingsUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatSettingsUpdateCopyWith<ChatSettingsUpdate> get copyWith => _$ChatSettingsUpdateCopyWithImpl<ChatSettingsUpdate>(this as ChatSettingsUpdate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ChatSettingsUpdate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatSettingsUpdate&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.provider, _this.provider) || other.provider == _this.provider)&&(identical(other.reasoningEffort, _this.reasoningEffort) || other.reasoningEffort == _this.reasoningEffort));
}


@override
int get hashCode {
  final _this = this as ChatSettingsUpdate;
  return Object.hash(runtimeType,_this.model,_this.provider,_this.reasoningEffort);
}

@override
String toString() {
  final _this = this as ChatSettingsUpdate;
  return 'ChatSettingsUpdate(model: ${_this.model}, provider: ${_this.provider}, reasoningEffort: ${_this.reasoningEffort})';
}


}

/// @nodoc
abstract mixin class $ChatSettingsUpdateCopyWith<$Res>  {
  factory $ChatSettingsUpdateCopyWith(ChatSettingsUpdate value, $Res Function(ChatSettingsUpdate) _then) = _$ChatSettingsUpdateCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? model,@JsonKey(disallowNullValue: true, includeIfNull: false) String? provider,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ChatSettingsUpdate._read_reasoningEffort, toJson: ChatSettingsUpdate._write_reasoningEffort) ChatSettingsUpdateReasoningEffort? reasoningEffort
});




}
/// @nodoc
class _$ChatSettingsUpdateCopyWithImpl<$Res>
    implements $ChatSettingsUpdateCopyWith<$Res> {
  _$ChatSettingsUpdateCopyWithImpl(this._self, this._then);

  final ChatSettingsUpdate _self;
  final $Res Function(ChatSettingsUpdate) _then;

/// Create a copy of ChatSettingsUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? model = freezed,Object? provider = freezed,Object? reasoningEffort = freezed,}) {
  return _then(ChatSettingsUpdate(
model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,provider: freezed == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String?,reasoningEffort: freezed == reasoningEffort ? _self.reasoningEffort : reasoningEffort // ignore: cast_nullable_to_non_nullable
as ChatSettingsUpdateReasoningEffort?,
  ));
}

}


/// Adds pattern-matching-related methods to [ChatSettingsUpdate].
extension ChatSettingsUpdatePatterns on ChatSettingsUpdate {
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
