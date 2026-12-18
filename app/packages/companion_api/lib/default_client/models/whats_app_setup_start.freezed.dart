// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'whats_app_setup_start.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WhatsAppSetupStart {


/// Create a copy of WhatsAppSetupStart
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WhatsAppSetupStartCopyWith<WhatsAppSetupStart> get copyWith => _$WhatsAppSetupStartCopyWithImpl<WhatsAppSetupStart>(this as WhatsAppSetupStart, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WhatsAppSetupStart;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WhatsAppSetupStart&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.allowedUsers, _this.allowedUsers) || other.allowedUsers == _this.allowedUsers)&&(identical(other.reset, _this.reset) || other.reset == _this.reset));
}


@override
int get hashCode {
  final _this = this as WhatsAppSetupStart;
  return Object.hash(runtimeType,_this.mode,_this.allowedUsers,_this.reset);
}

@override
String toString() {
  final _this = this as WhatsAppSetupStart;
  return 'WhatsAppSetupStart(mode: ${_this.mode}, allowedUsers: ${_this.allowedUsers}, reset: ${_this.reset})';
}


}

/// @nodoc
abstract mixin class $WhatsAppSetupStartCopyWith<$Res>  {
  factory $WhatsAppSetupStartCopyWith(WhatsAppSetupStart value, $Res Function(WhatsAppSetupStart) _then) = _$WhatsAppSetupStartCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: WhatsAppSetupStart._read_mode, toJson: WhatsAppSetupStart._write_mode) WhatsAppSetupStartMode? mode,@JsonKey(disallowNullValue: true, includeIfNull: false) String? allowedUsers,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? reset
});




}
/// @nodoc
class _$WhatsAppSetupStartCopyWithImpl<$Res>
    implements $WhatsAppSetupStartCopyWith<$Res> {
  _$WhatsAppSetupStartCopyWithImpl(this._self, this._then);

  final WhatsAppSetupStart _self;
  final $Res Function(WhatsAppSetupStart) _then;

/// Create a copy of WhatsAppSetupStart
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = freezed,Object? allowedUsers = freezed,Object? reset = freezed,}) {
  return _then(WhatsAppSetupStart(
mode: freezed == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as WhatsAppSetupStartMode?,allowedUsers: freezed == allowedUsers ? _self.allowedUsers : allowedUsers // ignore: cast_nullable_to_non_nullable
as String?,reset: freezed == reset ? _self.reset : reset // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [WhatsAppSetupStart].
extension WhatsAppSetupStartPatterns on WhatsAppSetupStart {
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
