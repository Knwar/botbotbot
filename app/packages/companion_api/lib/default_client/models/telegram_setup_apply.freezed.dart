// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'telegram_setup_apply.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TelegramSetupApply {


/// Create a copy of TelegramSetupApply
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TelegramSetupApplyCopyWith<TelegramSetupApply> get copyWith => _$TelegramSetupApplyCopyWithImpl<TelegramSetupApply>(this as TelegramSetupApply, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TelegramSetupApply;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TelegramSetupApply&&const DeepCollectionEquality().equals(other.allowedUserIds, _this.allowedUserIds));
}


@override
int get hashCode {
  final _this = this as TelegramSetupApply;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.allowedUserIds));
}

@override
String toString() {
  final _this = this as TelegramSetupApply;
  return 'TelegramSetupApply(allowedUserIds: ${_this.allowedUserIds})';
}


}

/// @nodoc
abstract mixin class $TelegramSetupApplyCopyWith<$Res>  {
  factory $TelegramSetupApplyCopyWith(TelegramSetupApply value, $Res Function(TelegramSetupApply) _then) = _$TelegramSetupApplyCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) List<String> allowedUserIds
});




}
/// @nodoc
class _$TelegramSetupApplyCopyWithImpl<$Res>
    implements $TelegramSetupApplyCopyWith<$Res> {
  _$TelegramSetupApplyCopyWithImpl(this._self, this._then);

  final TelegramSetupApply _self;
  final $Res Function(TelegramSetupApply) _then;

/// Create a copy of TelegramSetupApply
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? allowedUserIds = null,}) {
  return _then(TelegramSetupApply(
allowedUserIds: null == allowedUserIds ? _self.allowedUserIds : allowedUserIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [TelegramSetupApply].
extension TelegramSetupApplyPatterns on TelegramSetupApply {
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
