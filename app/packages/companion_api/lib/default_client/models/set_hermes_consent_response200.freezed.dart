// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'set_hermes_consent_response200.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SetHermesConsentResponse200 {


/// Create a copy of SetHermesConsentResponse200
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetHermesConsentResponse200CopyWith<SetHermesConsentResponse200> get copyWith => _$SetHermesConsentResponse200CopyWithImpl<SetHermesConsentResponse200>(this as SetHermesConsentResponse200, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SetHermesConsentResponse200;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetHermesConsentResponse200&&const DeepCollectionEquality().equals(other.consents, _this.consents)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as SetHermesConsentResponse200;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.consents),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as SetHermesConsentResponse200;
  return 'SetHermesConsentResponse200(consents: ${_this.consents}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $SetHermesConsentResponse200CopyWith<$Res>  {
  factory $SetHermesConsentResponse200CopyWith(SetHermesConsentResponse200 value, $Res Function(SetHermesConsentResponse200) _then) = _$SetHermesConsentResponse200CopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) List<HermesConsent> consents,@JsonKey(readValue: SetHermesConsentResponse200._extras, fromJson: SetHermesConsentResponse200._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$SetHermesConsentResponse200CopyWithImpl<$Res>
    implements $SetHermesConsentResponse200CopyWith<$Res> {
  _$SetHermesConsentResponse200CopyWithImpl(this._self, this._then);

  final SetHermesConsentResponse200 _self;
  final $Res Function(SetHermesConsentResponse200) _then;

/// Create a copy of SetHermesConsentResponse200
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? consents = null,Object? additionalProperties = null,}) {
  return _then(SetHermesConsentResponse200(
consents: null == consents ? _self.consents : consents // ignore: cast_nullable_to_non_nullable
as List<HermesConsent>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [SetHermesConsentResponse200].
extension SetHermesConsentResponse200Patterns on SetHermesConsentResponse200 {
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
