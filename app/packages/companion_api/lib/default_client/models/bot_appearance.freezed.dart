// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bot_appearance.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BotAppearance {


/// Create a copy of BotAppearance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BotAppearanceCopyWith<BotAppearance> get copyWith => _$BotAppearanceCopyWithImpl<BotAppearance>(this as BotAppearance, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BotAppearance;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BotAppearance&&(identical(other.avatar, _this.avatar) || other.avatar == _this.avatar)&&(identical(other.background, _this.background) || other.background == _this.background)&&const DeepCollectionEquality().equals(other.chats, _this.chats));
}


@override
int get hashCode {
  final _this = this as BotAppearance;
  return Object.hash(runtimeType,_this.avatar,_this.background,const DeepCollectionEquality().hash(_this.chats));
}

@override
String toString() {
  final _this = this as BotAppearance;
  return 'BotAppearance(avatar: ${_this.avatar}, background: ${_this.background}, chats: ${_this.chats})';
}


}

/// @nodoc
abstract mixin class $BotAppearanceCopyWith<$Res>  {
  factory $BotAppearanceCopyWith(BotAppearance value, $Res Function(BotAppearance) _then) = _$BotAppearanceCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) BotAvatar avatar,@JsonKey(required: true, disallowNullValue: true) ChatBackground background,@JsonKey(required: true, disallowNullValue: true) List<ChatBackgroundOverride> chats
});


$BotAvatarCopyWith<$Res> get avatar;$ChatBackgroundCopyWith<$Res> get background;

}
/// @nodoc
class _$BotAppearanceCopyWithImpl<$Res>
    implements $BotAppearanceCopyWith<$Res> {
  _$BotAppearanceCopyWithImpl(this._self, this._then);

  final BotAppearance _self;
  final $Res Function(BotAppearance) _then;

/// Create a copy of BotAppearance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? avatar = null,Object? background = null,Object? chats = null,}) {
  return _then(BotAppearance(
avatar: null == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as BotAvatar,background: null == background ? _self.background : background // ignore: cast_nullable_to_non_nullable
as ChatBackground,chats: null == chats ? _self.chats : chats // ignore: cast_nullable_to_non_nullable
as List<ChatBackgroundOverride>,
  ));
}
/// Create a copy of BotAppearance
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BotAvatarCopyWith<$Res> get avatar {
  
  return $BotAvatarCopyWith<$Res>(_self.avatar, (value) {
    return _then(_self.copyWith(avatar: value));
  });
}/// Create a copy of BotAppearance
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ChatBackgroundCopyWith<$Res> get background {
  
  return $ChatBackgroundCopyWith<$Res>(_self.background, (value) {
    return _then(_self.copyWith(background: value));
  });
}
}


/// Adds pattern-matching-related methods to [BotAppearance].
extension BotAppearancePatterns on BotAppearance {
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
