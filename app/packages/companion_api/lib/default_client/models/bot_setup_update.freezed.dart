// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bot_setup_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BotSetupUpdate {


/// Create a copy of BotSetupUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BotSetupUpdateCopyWith<BotSetupUpdate> get copyWith => _$BotSetupUpdateCopyWithImpl<BotSetupUpdate>(this as BotSetupUpdate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BotSetupUpdate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BotSetupUpdate&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.modelProvider, _this.modelProvider) || other.modelProvider == _this.modelProvider)&&const DeepCollectionEquality().equals(other.toolsets, _this.toolsets)&&(identical(other.messageOtherBots, _this.messageOtherBots) || other.messageOtherBots == _this.messageOtherBots));
}


@override
int get hashCode {
  final _this = this as BotSetupUpdate;
  return Object.hash(runtimeType,_this.description,_this.model,_this.modelProvider,const DeepCollectionEquality().hash(_this.toolsets),_this.messageOtherBots);
}

@override
String toString() {
  final _this = this as BotSetupUpdate;
  return 'BotSetupUpdate(description: ${_this.description}, model: ${_this.model}, modelProvider: ${_this.modelProvider}, toolsets: ${_this.toolsets}, messageOtherBots: ${_this.messageOtherBots})';
}


}

/// @nodoc
abstract mixin class $BotSetupUpdateCopyWith<$Res>  {
  factory $BotSetupUpdateCopyWith(BotSetupUpdate value, $Res Function(BotSetupUpdate) _then) = _$BotSetupUpdateCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? description,@JsonKey(includeIfNull: false) String? model,@JsonKey(includeIfNull: false) String? modelProvider,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: BotSetupUpdate._read_toolsets, toJson: BotSetupUpdate._write_toolsets) List<BotSetupUpdateToolsetsItem>? toolsets,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? messageOtherBots
});




}
/// @nodoc
class _$BotSetupUpdateCopyWithImpl<$Res>
    implements $BotSetupUpdateCopyWith<$Res> {
  _$BotSetupUpdateCopyWithImpl(this._self, this._then);

  final BotSetupUpdate _self;
  final $Res Function(BotSetupUpdate) _then;

/// Create a copy of BotSetupUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? description = freezed,Object? model = freezed,Object? modelProvider = freezed,Object? toolsets = freezed,Object? messageOtherBots = freezed,}) {
  return _then(BotSetupUpdate(
description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,modelProvider: freezed == modelProvider ? _self.modelProvider : modelProvider // ignore: cast_nullable_to_non_nullable
as String?,toolsets: freezed == toolsets ? _self.toolsets : toolsets // ignore: cast_nullable_to_non_nullable
as List<BotSetupUpdateToolsetsItem>?,messageOtherBots: freezed == messageOtherBots ? _self.messageOtherBots : messageOtherBots // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [BotSetupUpdate].
extension BotSetupUpdatePatterns on BotSetupUpdate {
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
