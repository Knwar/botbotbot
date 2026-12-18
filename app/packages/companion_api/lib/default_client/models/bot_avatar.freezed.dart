// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bot_avatar.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BotAvatar {


/// Create a copy of BotAvatar
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BotAvatarCopyWith<BotAvatar> get copyWith => _$BotAvatarCopyWithImpl<BotAvatar>(this as BotAvatar, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BotAvatar;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BotAvatar&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.seed, _this.seed) || other.seed == _this.seed)&&(identical(other.imageId, _this.imageId) || other.imageId == _this.imageId));
}


@override
int get hashCode {
  final _this = this as BotAvatar;
  return Object.hash(runtimeType,_this.kind,_this.seed,_this.imageId);
}

@override
String toString() {
  final _this = this as BotAvatar;
  return 'BotAvatar(kind: ${_this.kind}, seed: ${_this.seed}, imageId: ${_this.imageId})';
}


}

/// @nodoc
abstract mixin class $BotAvatarCopyWith<$Res>  {
  factory $BotAvatarCopyWith(BotAvatar value, $Res Function(BotAvatar) _then) = _$BotAvatarCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: BotAvatar._read_kind, toJson: BotAvatar._write_kind) BotAvatarKind kind,@JsonKey(required: true, disallowNullValue: true) String seed,@JsonKey(includeIfNull: false) String? imageId
});




}
/// @nodoc
class _$BotAvatarCopyWithImpl<$Res>
    implements $BotAvatarCopyWith<$Res> {
  _$BotAvatarCopyWithImpl(this._self, this._then);

  final BotAvatar _self;
  final $Res Function(BotAvatar) _then;

/// Create a copy of BotAvatar
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? seed = null,Object? imageId = freezed,}) {
  return _then(BotAvatar(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as BotAvatarKind,seed: null == seed ? _self.seed : seed // ignore: cast_nullable_to_non_nullable
as String,imageId: freezed == imageId ? _self.imageId : imageId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [BotAvatar].
extension BotAvatarPatterns on BotAvatar {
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
