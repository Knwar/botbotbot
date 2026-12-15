// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'push_registration_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PushRegistrationRequest {


/// Create a copy of PushRegistrationRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushRegistrationRequestCopyWith<PushRegistrationRequest> get copyWith => _$PushRegistrationRequestCopyWithImpl<PushRegistrationRequest>(this as PushRegistrationRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PushRegistrationRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushRegistrationRequest&&(identical(other.provider, _this.provider) || other.provider == _this.provider)&&(identical(other.endpoint, _this.endpoint) || other.endpoint == _this.endpoint)&&(identical(other.webpushKeys, _this.webpushKeys) || other.webpushKeys == _this.webpushKeys));
}


@override
int get hashCode {
  final _this = this as PushRegistrationRequest;
  return Object.hash(runtimeType,_this.provider,_this.endpoint,_this.webpushKeys);
}

@override
String toString() {
  final _this = this as PushRegistrationRequest;
  return 'PushRegistrationRequest(provider: ${_this.provider}, endpoint: ${_this.endpoint}, webpushKeys: ${_this.webpushKeys})';
}


}

/// @nodoc
abstract mixin class $PushRegistrationRequestCopyWith<$Res>  {
  factory $PushRegistrationRequestCopyWith(PushRegistrationRequest value, $Res Function(PushRegistrationRequest) _then) = _$PushRegistrationRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: PushRegistrationRequest._read_provider, toJson: PushRegistrationRequest._write_provider) PushRegistrationRequestProvider provider,@JsonKey(disallowNullValue: true, includeIfNull: false) String? endpoint,@JsonKey(disallowNullValue: true, includeIfNull: false) PushRegistrationRequestWebpushKeys? webpushKeys
});


$PushRegistrationRequestWebpushKeysCopyWith<$Res>? get webpushKeys;

}
/// @nodoc
class _$PushRegistrationRequestCopyWithImpl<$Res>
    implements $PushRegistrationRequestCopyWith<$Res> {
  _$PushRegistrationRequestCopyWithImpl(this._self, this._then);

  final PushRegistrationRequest _self;
  final $Res Function(PushRegistrationRequest) _then;

/// Create a copy of PushRegistrationRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? provider = null,Object? endpoint = freezed,Object? webpushKeys = freezed,}) {
  return _then(PushRegistrationRequest(
provider: null == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as PushRegistrationRequestProvider,endpoint: freezed == endpoint ? _self.endpoint : endpoint // ignore: cast_nullable_to_non_nullable
as String?,webpushKeys: freezed == webpushKeys ? _self.webpushKeys : webpushKeys // ignore: cast_nullable_to_non_nullable
as PushRegistrationRequestWebpushKeys?,
  ));
}
/// Create a copy of PushRegistrationRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PushRegistrationRequestWebpushKeysCopyWith<$Res>? get webpushKeys {
    if (_self.webpushKeys == null) {
    return null;
  }

  return $PushRegistrationRequestWebpushKeysCopyWith<$Res>(_self.webpushKeys!, (value) {
    return _then(_self.copyWith(webpushKeys: value));
  });
}
}


/// Adds pattern-matching-related methods to [PushRegistrationRequest].
extension PushRegistrationRequestPatterns on PushRegistrationRequest {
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
