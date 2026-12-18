// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_background.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ChatBackground {


/// Create a copy of ChatBackground
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatBackgroundCopyWith<ChatBackground> get copyWith => _$ChatBackgroundCopyWithImpl<ChatBackground>(this as ChatBackground, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ChatBackground;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatBackground&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.preset, _this.preset) || other.preset == _this.preset)&&(identical(other.imageId, _this.imageId) || other.imageId == _this.imageId)&&(identical(other.dim, _this.dim) || other.dim == _this.dim)&&(identical(other.blur, _this.blur) || other.blur == _this.blur));
}


@override
int get hashCode {
  final _this = this as ChatBackground;
  return Object.hash(runtimeType,_this.kind,_this.preset,_this.imageId,_this.dim,_this.blur);
}

@override
String toString() {
  final _this = this as ChatBackground;
  return 'ChatBackground(kind: ${_this.kind}, preset: ${_this.preset}, imageId: ${_this.imageId}, dim: ${_this.dim}, blur: ${_this.blur})';
}


}

/// @nodoc
abstract mixin class $ChatBackgroundCopyWith<$Res>  {
  factory $ChatBackgroundCopyWith(ChatBackground value, $Res Function(ChatBackground) _then) = _$ChatBackgroundCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: ChatBackground._read_kind, toJson: ChatBackground._write_kind) ChatBackgroundKind kind,@JsonKey(includeIfNull: false) String? preset,@JsonKey(includeIfNull: false) String? imageId,@JsonKey(disallowNullValue: true, includeIfNull: false) num? dim,@JsonKey(disallowNullValue: true, includeIfNull: false) num? blur
});




}
/// @nodoc
class _$ChatBackgroundCopyWithImpl<$Res>
    implements $ChatBackgroundCopyWith<$Res> {
  _$ChatBackgroundCopyWithImpl(this._self, this._then);

  final ChatBackground _self;
  final $Res Function(ChatBackground) _then;

/// Create a copy of ChatBackground
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? preset = freezed,Object? imageId = freezed,Object? dim = freezed,Object? blur = freezed,}) {
  return _then(ChatBackground(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ChatBackgroundKind,preset: freezed == preset ? _self.preset : preset // ignore: cast_nullable_to_non_nullable
as String?,imageId: freezed == imageId ? _self.imageId : imageId // ignore: cast_nullable_to_non_nullable
as String?,dim: freezed == dim ? _self.dim : dim // ignore: cast_nullable_to_non_nullable
as num?,blur: freezed == blur ? _self.blur : blur // ignore: cast_nullable_to_non_nullable
as num?,
  ));
}

}


/// Adds pattern-matching-related methods to [ChatBackground].
extension ChatBackgroundPatterns on ChatBackground {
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
