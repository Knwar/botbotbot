// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hermes_connection.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HermesConnection {


/// Create a copy of HermesConnection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesConnectionCopyWith<HermesConnection> get copyWith => _$HermesConnectionCopyWithImpl<HermesConnection>(this as HermesConnection, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HermesConnection;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesConnection&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.webUrl, _this.webUrl) || other.webUrl == _this.webUrl)&&(identical(other.apiUrl, _this.apiUrl) || other.apiUrl == _this.apiUrl)&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.versionStanding, _this.versionStanding) || other.versionStanding == _this.versionStanding)&&(identical(other.signIn, _this.signIn) || other.signIn == _this.signIn)&&const DeepCollectionEquality().equals(other.checks, _this.checks)&&const DeepCollectionEquality().equals(other.features, _this.features)&&const DeepCollectionEquality().equals(other.bots, _this.bots)&&const DeepCollectionEquality().equals(other.consents, _this.consents)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as HermesConnection;
  return Object.hash(runtimeType,_this.mode,_this.webUrl,_this.apiUrl,_this.version,_this.versionStanding,_this.signIn,const DeepCollectionEquality().hash(_this.checks),const DeepCollectionEquality().hash(_this.features),const DeepCollectionEquality().hash(_this.bots),const DeepCollectionEquality().hash(_this.consents),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as HermesConnection;
  return 'HermesConnection(mode: ${_this.mode}, webUrl: ${_this.webUrl}, apiUrl: ${_this.apiUrl}, version: ${_this.version}, versionStanding: ${_this.versionStanding}, signIn: ${_this.signIn}, checks: ${_this.checks}, features: ${_this.features}, bots: ${_this.bots}, consents: ${_this.consents}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $HermesConnectionCopyWith<$Res>  {
  factory $HermesConnectionCopyWith(HermesConnection value, $Res Function(HermesConnection) _then) = _$HermesConnectionCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: HermesConnection._read_mode, toJson: HermesConnection._write_mode) HermesConnectionMode mode,@JsonKey(required: true) String? webUrl,@JsonKey(required: true, disallowNullValue: true) String apiUrl,@JsonKey(required: true) String? version,@JsonKey(required: true, fromJson: HermesConnection._read_versionStanding, toJson: HermesConnection._write_versionStanding) HermesConnectionVersionStanding? versionStanding,@JsonKey(required: true) HermesSignIn? signIn,@JsonKey(required: true, disallowNullValue: true) List<HermesCheck> checks,@JsonKey(required: true, disallowNullValue: true) List<HermesFeature> features,@JsonKey(required: true, disallowNullValue: true) List<HermesConnectionBotsItem> bots,@JsonKey(required: true, disallowNullValue: true) List<HermesConsent> consents,@JsonKey(readValue: HermesConnection._extras, fromJson: HermesConnection._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$HermesSignInCopyWith<$Res>? get signIn;

}
/// @nodoc
class _$HermesConnectionCopyWithImpl<$Res>
    implements $HermesConnectionCopyWith<$Res> {
  _$HermesConnectionCopyWithImpl(this._self, this._then);

  final HermesConnection _self;
  final $Res Function(HermesConnection) _then;

/// Create a copy of HermesConnection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? webUrl = freezed,Object? apiUrl = null,Object? version = freezed,Object? versionStanding = freezed,Object? signIn = freezed,Object? checks = null,Object? features = null,Object? bots = null,Object? consents = null,Object? additionalProperties = null,}) {
  return _then(HermesConnection(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as HermesConnectionMode,webUrl: freezed == webUrl ? _self.webUrl : webUrl // ignore: cast_nullable_to_non_nullable
as String?,apiUrl: null == apiUrl ? _self.apiUrl : apiUrl // ignore: cast_nullable_to_non_nullable
as String,version: freezed == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String?,versionStanding: freezed == versionStanding ? _self.versionStanding : versionStanding // ignore: cast_nullable_to_non_nullable
as HermesConnectionVersionStanding?,signIn: freezed == signIn ? _self.signIn : signIn // ignore: cast_nullable_to_non_nullable
as HermesSignIn?,checks: null == checks ? _self.checks : checks // ignore: cast_nullable_to_non_nullable
as List<HermesCheck>,features: null == features ? _self.features : features // ignore: cast_nullable_to_non_nullable
as List<HermesFeature>,bots: null == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as List<HermesConnectionBotsItem>,consents: null == consents ? _self.consents : consents // ignore: cast_nullable_to_non_nullable
as List<HermesConsent>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of HermesConnection
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HermesSignInCopyWith<$Res>? get signIn {
    if (_self.signIn == null) {
    return null;
  }

  return $HermesSignInCopyWith<$Res>(_self.signIn!, (value) {
    return _then(_self.copyWith(signIn: value));
  });
}
}


/// Adds pattern-matching-related methods to [HermesConnection].
extension HermesConnectionPatterns on HermesConnection {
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
