// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'telegram_setup_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TelegramSetupStatus {


/// Create a copy of TelegramSetupStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TelegramSetupStatusCopyWith<TelegramSetupStatus> get copyWith => _$TelegramSetupStatusCopyWithImpl<TelegramSetupStatus>(this as TelegramSetupStatus, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TelegramSetupStatus;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TelegramSetupStatus&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.botUsername, _this.botUsername) || other.botUsername == _this.botUsername)&&(identical(other.ownerUserId, _this.ownerUserId) || other.ownerUserId == _this.ownerUserId)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as TelegramSetupStatus;
  return Object.hash(runtimeType,_this.status,_this.botUsername,_this.ownerUserId,_this.expiresAt,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as TelegramSetupStatus;
  return 'TelegramSetupStatus(status: ${_this.status}, botUsername: ${_this.botUsername}, ownerUserId: ${_this.ownerUserId}, expiresAt: ${_this.expiresAt}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $TelegramSetupStatusCopyWith<$Res>  {
  factory $TelegramSetupStatusCopyWith(TelegramSetupStatus value, $Res Function(TelegramSetupStatus) _then) = _$TelegramSetupStatusCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: TelegramSetupStatus._read_status, toJson: TelegramSetupStatus._write_status) TelegramSetupStatusStatus status,@JsonKey(required: true) String? botUsername,@JsonKey(required: true) String? ownerUserId,@JsonKey(required: true) String? expiresAt,@JsonKey(readValue: TelegramSetupStatus._extras, fromJson: TelegramSetupStatus._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$TelegramSetupStatusCopyWithImpl<$Res>
    implements $TelegramSetupStatusCopyWith<$Res> {
  _$TelegramSetupStatusCopyWithImpl(this._self, this._then);

  final TelegramSetupStatus _self;
  final $Res Function(TelegramSetupStatus) _then;

/// Create a copy of TelegramSetupStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? botUsername = freezed,Object? ownerUserId = freezed,Object? expiresAt = freezed,Object? additionalProperties = null,}) {
  return _then(TelegramSetupStatus(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TelegramSetupStatusStatus,botUsername: freezed == botUsername ? _self.botUsername : botUsername // ignore: cast_nullable_to_non_nullable
as String?,ownerUserId: freezed == ownerUserId ? _self.ownerUserId : ownerUserId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [TelegramSetupStatus].
extension TelegramSetupStatusPatterns on TelegramSetupStatus {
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
