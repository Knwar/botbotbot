// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'messaging_applied.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MessagingApplied {


/// Create a copy of MessagingApplied
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MessagingAppliedCopyWith<MessagingApplied> get copyWith => _$MessagingAppliedCopyWithImpl<MessagingApplied>(this as MessagingApplied, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MessagingApplied;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MessagingApplied&&(identical(other.restartNeeded, _this.restartNeeded) || other.restartNeeded == _this.restartNeeded)&&(identical(other.botUsername, _this.botUsername) || other.botUsername == _this.botUsername)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MessagingApplied;
  return Object.hash(runtimeType,_this.restartNeeded,_this.botUsername,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MessagingApplied;
  return 'MessagingApplied(restartNeeded: ${_this.restartNeeded}, botUsername: ${_this.botUsername}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MessagingAppliedCopyWith<$Res>  {
  factory $MessagingAppliedCopyWith(MessagingApplied value, $Res Function(MessagingApplied) _then) = _$MessagingAppliedCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool restartNeeded,@JsonKey(required: true) String? botUsername,@JsonKey(readValue: MessagingApplied._extras, fromJson: MessagingApplied._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MessagingAppliedCopyWithImpl<$Res>
    implements $MessagingAppliedCopyWith<$Res> {
  _$MessagingAppliedCopyWithImpl(this._self, this._then);

  final MessagingApplied _self;
  final $Res Function(MessagingApplied) _then;

/// Create a copy of MessagingApplied
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? restartNeeded = null,Object? botUsername = freezed,Object? additionalProperties = null,}) {
  return _then(MessagingApplied(
restartNeeded: null == restartNeeded ? _self.restartNeeded : restartNeeded // ignore: cast_nullable_to_non_nullable
as bool,botUsername: freezed == botUsername ? _self.botUsername : botUsername // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MessagingApplied].
extension MessagingAppliedPatterns on MessagingApplied {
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
