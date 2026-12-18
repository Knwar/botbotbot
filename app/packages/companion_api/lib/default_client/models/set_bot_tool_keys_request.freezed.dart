// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'set_bot_tool_keys_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SetBotToolKeysRequest {


/// Create a copy of SetBotToolKeysRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetBotToolKeysRequestCopyWith<SetBotToolKeysRequest> get copyWith => _$SetBotToolKeysRequestCopyWithImpl<SetBotToolKeysRequest>(this as SetBotToolKeysRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SetBotToolKeysRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetBotToolKeysRequest&&const DeepCollectionEquality().equals(other.values, _this.values)&&(identical(other.allBots, _this.allBots) || other.allBots == _this.allBots));
}


@override
int get hashCode {
  final _this = this as SetBotToolKeysRequest;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.values),_this.allBots);
}

@override
String toString() {
  final _this = this as SetBotToolKeysRequest;
  return 'SetBotToolKeysRequest(values: ${_this.values}, allBots: ${_this.allBots})';
}


}

/// @nodoc
abstract mixin class $SetBotToolKeysRequestCopyWith<$Res>  {
  factory $SetBotToolKeysRequestCopyWith(SetBotToolKeysRequest value, $Res Function(SetBotToolKeysRequest) _then) = _$SetBotToolKeysRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) Map<String, String> values,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? allBots
});




}
/// @nodoc
class _$SetBotToolKeysRequestCopyWithImpl<$Res>
    implements $SetBotToolKeysRequestCopyWith<$Res> {
  _$SetBotToolKeysRequestCopyWithImpl(this._self, this._then);

  final SetBotToolKeysRequest _self;
  final $Res Function(SetBotToolKeysRequest) _then;

/// Create a copy of SetBotToolKeysRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? values = null,Object? allBots = freezed,}) {
  return _then(SetBotToolKeysRequest(
values: null == values ? _self.values : values // ignore: cast_nullable_to_non_nullable
as Map<String, String>,allBots: freezed == allBots ? _self.allBots : allBots // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [SetBotToolKeysRequest].
extension SetBotToolKeysRequestPatterns on SetBotToolKeysRequest {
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
