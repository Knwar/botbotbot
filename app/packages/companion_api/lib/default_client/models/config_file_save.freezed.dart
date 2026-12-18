// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'config_file_save.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ConfigFileSave {


/// Create a copy of ConfigFileSave
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConfigFileSaveCopyWith<ConfigFileSave> get copyWith => _$ConfigFileSaveCopyWithImpl<ConfigFileSave>(this as ConfigFileSave, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ConfigFileSave;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConfigFileSave&&(identical(other.bot, _this.bot) || other.bot == _this.bot)&&(identical(other.yaml, _this.yaml) || other.yaml == _this.yaml)&&(identical(other.restartGateway, _this.restartGateway) || other.restartGateway == _this.restartGateway));
}


@override
int get hashCode {
  final _this = this as ConfigFileSave;
  return Object.hash(runtimeType,_this.bot,_this.yaml,_this.restartGateway);
}

@override
String toString() {
  final _this = this as ConfigFileSave;
  return 'ConfigFileSave(bot: ${_this.bot}, yaml: ${_this.yaml}, restartGateway: ${_this.restartGateway})';
}


}

/// @nodoc
abstract mixin class $ConfigFileSaveCopyWith<$Res>  {
  factory $ConfigFileSaveCopyWith(ConfigFileSave value, $Res Function(ConfigFileSave) _then) = _$ConfigFileSaveCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? bot,@JsonKey(required: true, disallowNullValue: true) String yaml,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? restartGateway
});




}
/// @nodoc
class _$ConfigFileSaveCopyWithImpl<$Res>
    implements $ConfigFileSaveCopyWith<$Res> {
  _$ConfigFileSaveCopyWithImpl(this._self, this._then);

  final ConfigFileSave _self;
  final $Res Function(ConfigFileSave) _then;

/// Create a copy of ConfigFileSave
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bot = freezed,Object? yaml = null,Object? restartGateway = freezed,}) {
  return _then(ConfigFileSave(
bot: freezed == bot ? _self.bot : bot // ignore: cast_nullable_to_non_nullable
as String?,yaml: null == yaml ? _self.yaml : yaml // ignore: cast_nullable_to_non_nullable
as String,restartGateway: freezed == restartGateway ? _self.restartGateway : restartGateway // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [ConfigFileSave].
extension ConfigFileSavePatterns on ConfigFileSave {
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
