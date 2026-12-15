// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'push_registration_request_webpush_keys.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PushRegistrationRequestWebpushKeys {


/// Create a copy of PushRegistrationRequestWebpushKeys
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushRegistrationRequestWebpushKeysCopyWith<PushRegistrationRequestWebpushKeys> get copyWith => _$PushRegistrationRequestWebpushKeysCopyWithImpl<PushRegistrationRequestWebpushKeys>(this as PushRegistrationRequestWebpushKeys, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PushRegistrationRequestWebpushKeys;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushRegistrationRequestWebpushKeys&&(identical(other.p256dh, _this.p256dh) || other.p256dh == _this.p256dh)&&(identical(other.auth, _this.auth) || other.auth == _this.auth));
}


@override
int get hashCode {
  final _this = this as PushRegistrationRequestWebpushKeys;
  return Object.hash(runtimeType,_this.p256dh,_this.auth);
}

@override
String toString() {
  final _this = this as PushRegistrationRequestWebpushKeys;
  return 'PushRegistrationRequestWebpushKeys(p256dh: ${_this.p256dh}, auth: ${_this.auth})';
}


}

/// @nodoc
abstract mixin class $PushRegistrationRequestWebpushKeysCopyWith<$Res>  {
  factory $PushRegistrationRequestWebpushKeysCopyWith(PushRegistrationRequestWebpushKeys value, $Res Function(PushRegistrationRequestWebpushKeys) _then) = _$PushRegistrationRequestWebpushKeysCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String p256dh,@JsonKey(required: true, disallowNullValue: true) String auth
});




}
/// @nodoc
class _$PushRegistrationRequestWebpushKeysCopyWithImpl<$Res>
    implements $PushRegistrationRequestWebpushKeysCopyWith<$Res> {
  _$PushRegistrationRequestWebpushKeysCopyWithImpl(this._self, this._then);

  final PushRegistrationRequestWebpushKeys _self;
  final $Res Function(PushRegistrationRequestWebpushKeys) _then;

/// Create a copy of PushRegistrationRequestWebpushKeys
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? p256dh = null,Object? auth = null,}) {
  return _then(PushRegistrationRequestWebpushKeys(
p256dh: null == p256dh ? _self.p256dh : p256dh // ignore: cast_nullable_to_non_nullable
as String,auth: null == auth ? _self.auth : auth // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PushRegistrationRequestWebpushKeys].
extension PushRegistrationRequestWebpushKeysPatterns on PushRegistrationRequestWebpushKeys {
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
