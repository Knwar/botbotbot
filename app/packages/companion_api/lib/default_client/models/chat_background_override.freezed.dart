// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_background_override.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ChatBackgroundOverride {


/// Create a copy of ChatBackgroundOverride
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatBackgroundOverrideCopyWith<ChatBackgroundOverride> get copyWith => _$ChatBackgroundOverrideCopyWithImpl<ChatBackgroundOverride>(this as ChatBackgroundOverride, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ChatBackgroundOverride;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatBackgroundOverride&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.background, _this.background) || other.background == _this.background));
}


@override
int get hashCode {
  final _this = this as ChatBackgroundOverride;
  return Object.hash(runtimeType,_this.sessionId,_this.background);
}

@override
String toString() {
  final _this = this as ChatBackgroundOverride;
  return 'ChatBackgroundOverride(sessionId: ${_this.sessionId}, background: ${_this.background})';
}


}

/// @nodoc
abstract mixin class $ChatBackgroundOverrideCopyWith<$Res>  {
  factory $ChatBackgroundOverrideCopyWith(ChatBackgroundOverride value, $Res Function(ChatBackgroundOverride) _then) = _$ChatBackgroundOverrideCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String sessionId,@JsonKey(required: true, disallowNullValue: true) ChatBackground background
});


$ChatBackgroundCopyWith<$Res> get background;

}
/// @nodoc
class _$ChatBackgroundOverrideCopyWithImpl<$Res>
    implements $ChatBackgroundOverrideCopyWith<$Res> {
  _$ChatBackgroundOverrideCopyWithImpl(this._self, this._then);

  final ChatBackgroundOverride _self;
  final $Res Function(ChatBackgroundOverride) _then;

/// Create a copy of ChatBackgroundOverride
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? background = null,}) {
  return _then(ChatBackgroundOverride(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,background: null == background ? _self.background : background // ignore: cast_nullable_to_non_nullable
as ChatBackground,
  ));
}
/// Create a copy of ChatBackgroundOverride
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ChatBackgroundCopyWith<$Res> get background {
  
  return $ChatBackgroundCopyWith<$Res>(_self.background, (value) {
    return _then(_self.copyWith(background: value));
  });
}
}


/// Adds pattern-matching-related methods to [ChatBackgroundOverride].
extension ChatBackgroundOverridePatterns on ChatBackgroundOverride {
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
