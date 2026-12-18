// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'start_hermes_browser_sign_in_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StartHermesBrowserSignInRequest {


/// Create a copy of StartHermesBrowserSignInRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StartHermesBrowserSignInRequestCopyWith<StartHermesBrowserSignInRequest> get copyWith => _$StartHermesBrowserSignInRequestCopyWithImpl<StartHermesBrowserSignInRequest>(this as StartHermesBrowserSignInRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StartHermesBrowserSignInRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StartHermesBrowserSignInRequest&&(identical(other.redirectUri, _this.redirectUri) || other.redirectUri == _this.redirectUri)&&(identical(other.provider, _this.provider) || other.provider == _this.provider));
}


@override
int get hashCode {
  final _this = this as StartHermesBrowserSignInRequest;
  return Object.hash(runtimeType,_this.redirectUri,_this.provider);
}

@override
String toString() {
  final _this = this as StartHermesBrowserSignInRequest;
  return 'StartHermesBrowserSignInRequest(redirectUri: ${_this.redirectUri}, provider: ${_this.provider})';
}


}

/// @nodoc
abstract mixin class $StartHermesBrowserSignInRequestCopyWith<$Res>  {
  factory $StartHermesBrowserSignInRequestCopyWith(StartHermesBrowserSignInRequest value, $Res Function(StartHermesBrowserSignInRequest) _then) = _$StartHermesBrowserSignInRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String redirectUri,@JsonKey(disallowNullValue: true, includeIfNull: false) String? provider
});




}
/// @nodoc
class _$StartHermesBrowserSignInRequestCopyWithImpl<$Res>
    implements $StartHermesBrowserSignInRequestCopyWith<$Res> {
  _$StartHermesBrowserSignInRequestCopyWithImpl(this._self, this._then);

  final StartHermesBrowserSignInRequest _self;
  final $Res Function(StartHermesBrowserSignInRequest) _then;

/// Create a copy of StartHermesBrowserSignInRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? redirectUri = null,Object? provider = freezed,}) {
  return _then(StartHermesBrowserSignInRequest(
redirectUri: null == redirectUri ? _self.redirectUri : redirectUri // ignore: cast_nullable_to_non_nullable
as String,provider: freezed == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [StartHermesBrowserSignInRequest].
extension StartHermesBrowserSignInRequestPatterns on StartHermesBrowserSignInRequest {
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
