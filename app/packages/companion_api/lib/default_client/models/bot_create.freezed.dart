// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bot_create.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BotCreate {


/// Create a copy of BotCreate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BotCreateCopyWith<BotCreate> get copyWith => _$BotCreateCopyWithImpl<BotCreate>(this as BotCreate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BotCreate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BotCreate&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.color, _this.color) || other.color == _this.color)&&(identical(other.avatar, _this.avatar) || other.avatar == _this.avatar)&&(identical(other.avatarSeed, _this.avatarSeed) || other.avatarSeed == _this.avatarSeed)&&(identical(other.soul, _this.soul) || other.soul == _this.soul)&&(identical(other.cloneFrom, _this.cloneFrom) || other.cloneFrom == _this.cloneFrom)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.modelProvider, _this.modelProvider) || other.modelProvider == _this.modelProvider)&&const DeepCollectionEquality().equals(other.toolsets, _this.toolsets)&&(identical(other.messageOtherBots, _this.messageOtherBots) || other.messageOtherBots == _this.messageOtherBots));
}


@override
int get hashCode {
  final _this = this as BotCreate;
  return Object.hash(runtimeType,_this.id,_this.displayName,_this.role,_this.description,_this.color,_this.avatar,_this.avatarSeed,_this.soul,_this.cloneFrom,_this.model,_this.modelProvider,const DeepCollectionEquality().hash(_this.toolsets),_this.messageOtherBots);
}

@override
String toString() {
  final _this = this as BotCreate;
  return 'BotCreate(id: ${_this.id}, displayName: ${_this.displayName}, role: ${_this.role}, description: ${_this.description}, color: ${_this.color}, avatar: ${_this.avatar}, avatarSeed: ${_this.avatarSeed}, soul: ${_this.soul}, cloneFrom: ${_this.cloneFrom}, model: ${_this.model}, modelProvider: ${_this.modelProvider}, toolsets: ${_this.toolsets}, messageOtherBots: ${_this.messageOtherBots})';
}


}

/// @nodoc
abstract mixin class $BotCreateCopyWith<$Res>  {
  factory $BotCreateCopyWith(BotCreate value, $Res Function(BotCreate) _then) = _$BotCreateCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String displayName,@JsonKey(includeIfNull: false) String? role,@JsonKey(includeIfNull: false) String? description,@JsonKey(includeIfNull: false) String? color,@JsonKey(includeIfNull: false) String? avatar,@JsonKey(includeIfNull: false) String? avatarSeed,@JsonKey(includeIfNull: false) String? soul,@JsonKey(includeIfNull: false) String? cloneFrom,@JsonKey(includeIfNull: false) String? model,@JsonKey(includeIfNull: false) String? modelProvider,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: BotCreate._read_toolsets, toJson: BotCreate._write_toolsets) List<BotCreateToolsetsItem>? toolsets,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? messageOtherBots
});




}
/// @nodoc
class _$BotCreateCopyWithImpl<$Res>
    implements $BotCreateCopyWith<$Res> {
  _$BotCreateCopyWithImpl(this._self, this._then);

  final BotCreate _self;
  final $Res Function(BotCreate) _then;

/// Create a copy of BotCreate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? displayName = null,Object? role = freezed,Object? description = freezed,Object? color = freezed,Object? avatar = freezed,Object? avatarSeed = freezed,Object? soul = freezed,Object? cloneFrom = freezed,Object? model = freezed,Object? modelProvider = freezed,Object? toolsets = freezed,Object? messageOtherBots = freezed,}) {
  return _then(BotCreate(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,color: freezed == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as String?,avatar: freezed == avatar ? _self.avatar : avatar // ignore: cast_nullable_to_non_nullable
as String?,avatarSeed: freezed == avatarSeed ? _self.avatarSeed : avatarSeed // ignore: cast_nullable_to_non_nullable
as String?,soul: freezed == soul ? _self.soul : soul // ignore: cast_nullable_to_non_nullable
as String?,cloneFrom: freezed == cloneFrom ? _self.cloneFrom : cloneFrom // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,modelProvider: freezed == modelProvider ? _self.modelProvider : modelProvider // ignore: cast_nullable_to_non_nullable
as String?,toolsets: freezed == toolsets ? _self.toolsets : toolsets // ignore: cast_nullable_to_non_nullable
as List<BotCreateToolsetsItem>?,messageOtherBots: freezed == messageOtherBots ? _self.messageOtherBots : messageOtherBots // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [BotCreate].
extension BotCreatePatterns on BotCreate {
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
