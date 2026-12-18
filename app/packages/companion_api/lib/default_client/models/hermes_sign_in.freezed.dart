// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hermes_sign_in.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HermesSignIn {


/// Create a copy of HermesSignIn
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesSignInCopyWith<HermesSignIn> get copyWith => _$HermesSignInCopyWithImpl<HermesSignIn>(this as HermesSignIn, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HermesSignIn;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesSignIn&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.signedIn, _this.signedIn) || other.signedIn == _this.signedIn)&&(identical(other.fromEnv, _this.fromEnv) || other.fromEnv == _this.fromEnv)&&(identical(other.user, _this.user) || other.user == _this.user)&&(identical(other.provider, _this.provider) || other.provider == _this.provider)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&const DeepCollectionEquality().equals(other.providers, _this.providers)&&(identical(other.webPublicUrl, _this.webPublicUrl) || other.webPublicUrl == _this.webPublicUrl)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as HermesSignIn;
  return Object.hash(runtimeType,_this.kind,_this.signedIn,_this.fromEnv,_this.user,_this.provider,_this.expiresAt,const DeepCollectionEquality().hash(_this.providers),_this.webPublicUrl,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as HermesSignIn;
  return 'HermesSignIn(kind: ${_this.kind}, signedIn: ${_this.signedIn}, fromEnv: ${_this.fromEnv}, user: ${_this.user}, provider: ${_this.provider}, expiresAt: ${_this.expiresAt}, providers: ${_this.providers}, webPublicUrl: ${_this.webPublicUrl}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $HermesSignInCopyWith<$Res>  {
  factory $HermesSignInCopyWith(HermesSignIn value, $Res Function(HermesSignIn) _then) = _$HermesSignInCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: HermesSignIn._read_kind, toJson: HermesSignIn._write_kind) HermesSignInKind kind,@JsonKey(required: true, disallowNullValue: true) bool signedIn,@JsonKey(required: true, disallowNullValue: true) bool fromEnv,@JsonKey(required: true) String? user,@JsonKey(required: true) String? provider,@JsonKey(required: true, fromJson: HermesSignIn._read_expiresAt, toJson: HermesSignIn._write_expiresAt) DateTime? expiresAt,@JsonKey(required: true, disallowNullValue: true) List<HermesSignInProvidersItem> providers,@JsonKey(required: true) String? webPublicUrl,@JsonKey(readValue: HermesSignIn._extras, fromJson: HermesSignIn._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$HermesSignInCopyWithImpl<$Res>
    implements $HermesSignInCopyWith<$Res> {
  _$HermesSignInCopyWithImpl(this._self, this._then);

  final HermesSignIn _self;
  final $Res Function(HermesSignIn) _then;

/// Create a copy of HermesSignIn
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? signedIn = null,Object? fromEnv = null,Object? user = freezed,Object? provider = freezed,Object? expiresAt = freezed,Object? providers = null,Object? webPublicUrl = freezed,Object? additionalProperties = null,}) {
  return _then(HermesSignIn(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as HermesSignInKind,signedIn: null == signedIn ? _self.signedIn : signedIn // ignore: cast_nullable_to_non_nullable
as bool,fromEnv: null == fromEnv ? _self.fromEnv : fromEnv // ignore: cast_nullable_to_non_nullable
as bool,user: freezed == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as String?,provider: freezed == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,providers: null == providers ? _self.providers : providers // ignore: cast_nullable_to_non_nullable
as List<HermesSignInProvidersItem>,webPublicUrl: freezed == webPublicUrl ? _self.webPublicUrl : webPublicUrl // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [HermesSignIn].
extension HermesSignInPatterns on HermesSignIn {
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
