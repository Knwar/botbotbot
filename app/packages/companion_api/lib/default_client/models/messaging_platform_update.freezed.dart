// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'messaging_platform_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MessagingPlatformUpdate {


/// Create a copy of MessagingPlatformUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MessagingPlatformUpdateCopyWith<MessagingPlatformUpdate> get copyWith => _$MessagingPlatformUpdateCopyWithImpl<MessagingPlatformUpdate>(this as MessagingPlatformUpdate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MessagingPlatformUpdate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MessagingPlatformUpdate&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&const DeepCollectionEquality().equals(other.values, _this.values)&&const DeepCollectionEquality().equals(other.clear, _this.clear));
}


@override
int get hashCode {
  final _this = this as MessagingPlatformUpdate;
  return Object.hash(runtimeType,_this.enabled,const DeepCollectionEquality().hash(_this.values),const DeepCollectionEquality().hash(_this.clear));
}

@override
String toString() {
  final _this = this as MessagingPlatformUpdate;
  return 'MessagingPlatformUpdate(enabled: ${_this.enabled}, values: ${_this.values}, clear: ${_this.clear})';
}


}

/// @nodoc
abstract mixin class $MessagingPlatformUpdateCopyWith<$Res>  {
  factory $MessagingPlatformUpdateCopyWith(MessagingPlatformUpdate value, $Res Function(MessagingPlatformUpdate) _then) = _$MessagingPlatformUpdateCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) bool? enabled,@JsonKey(disallowNullValue: true, includeIfNull: false) Map<String, String>? values,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? clear
});




}
/// @nodoc
class _$MessagingPlatformUpdateCopyWithImpl<$Res>
    implements $MessagingPlatformUpdateCopyWith<$Res> {
  _$MessagingPlatformUpdateCopyWithImpl(this._self, this._then);

  final MessagingPlatformUpdate _self;
  final $Res Function(MessagingPlatformUpdate) _then;

/// Create a copy of MessagingPlatformUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = freezed,Object? values = freezed,Object? clear = freezed,}) {
  return _then(MessagingPlatformUpdate(
enabled: freezed == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool?,values: freezed == values ? _self.values : values // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,clear: freezed == clear ? _self.clear : clear // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}


/// Adds pattern-matching-related methods to [MessagingPlatformUpdate].
extension MessagingPlatformUpdatePatterns on MessagingPlatformUpdate {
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
