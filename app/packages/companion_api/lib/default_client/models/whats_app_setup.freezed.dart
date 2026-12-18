// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'whats_app_setup.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WhatsAppSetup {


/// Create a copy of WhatsAppSetup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WhatsAppSetupCopyWith<WhatsAppSetup> get copyWith => _$WhatsAppSetupCopyWithImpl<WhatsAppSetup>(this as WhatsAppSetup, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WhatsAppSetup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WhatsAppSetup&&(identical(other.setupId, _this.setupId) || other.setupId == _this.setupId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.qrPayload, _this.qrPayload) || other.qrPayload == _this.qrPayload)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.accountName, _this.accountName) || other.accountName == _this.accountName)&&(identical(other.accountPhone, _this.accountPhone) || other.accountPhone == _this.accountPhone)&&(identical(other.error, _this.error) || other.error == _this.error)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as WhatsAppSetup;
  return Object.hash(runtimeType,_this.setupId,_this.status,_this.qrPayload,_this.expiresAt,_this.mode,_this.accountName,_this.accountPhone,_this.error,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as WhatsAppSetup;
  return 'WhatsAppSetup(setupId: ${_this.setupId}, status: ${_this.status}, qrPayload: ${_this.qrPayload}, expiresAt: ${_this.expiresAt}, mode: ${_this.mode}, accountName: ${_this.accountName}, accountPhone: ${_this.accountPhone}, error: ${_this.error}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $WhatsAppSetupCopyWith<$Res>  {
  factory $WhatsAppSetupCopyWith(WhatsAppSetup value, $Res Function(WhatsAppSetup) _then) = _$WhatsAppSetupCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String setupId,@JsonKey(required: true, disallowNullValue: true) String status,@JsonKey(required: true) String? qrPayload,@JsonKey(required: true) String? expiresAt,@JsonKey(required: true) String? mode,@JsonKey(required: true) String? accountName,@JsonKey(required: true) String? accountPhone,@JsonKey(required: true) String? error,@JsonKey(readValue: WhatsAppSetup._extras, fromJson: WhatsAppSetup._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$WhatsAppSetupCopyWithImpl<$Res>
    implements $WhatsAppSetupCopyWith<$Res> {
  _$WhatsAppSetupCopyWithImpl(this._self, this._then);

  final WhatsAppSetup _self;
  final $Res Function(WhatsAppSetup) _then;

/// Create a copy of WhatsAppSetup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? setupId = null,Object? status = null,Object? qrPayload = freezed,Object? expiresAt = freezed,Object? mode = freezed,Object? accountName = freezed,Object? accountPhone = freezed,Object? error = freezed,Object? additionalProperties = null,}) {
  return _then(WhatsAppSetup(
setupId: null == setupId ? _self.setupId : setupId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,qrPayload: freezed == qrPayload ? _self.qrPayload : qrPayload // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,mode: freezed == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String?,accountName: freezed == accountName ? _self.accountName : accountName // ignore: cast_nullable_to_non_nullable
as String?,accountPhone: freezed == accountPhone ? _self.accountPhone : accountPhone // ignore: cast_nullable_to_non_nullable
as String?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [WhatsAppSetup].
extension WhatsAppSetupPatterns on WhatsAppSetup {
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
