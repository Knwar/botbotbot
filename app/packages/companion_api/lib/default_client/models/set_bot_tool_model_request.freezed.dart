// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'set_bot_tool_model_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SetBotToolModelRequest {


/// Create a copy of SetBotToolModelRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetBotToolModelRequestCopyWith<SetBotToolModelRequest> get copyWith => _$SetBotToolModelRequestCopyWithImpl<SetBotToolModelRequest>(this as SetBotToolModelRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SetBotToolModelRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetBotToolModelRequest&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.allBots, _this.allBots) || other.allBots == _this.allBots));
}


@override
int get hashCode {
  final _this = this as SetBotToolModelRequest;
  return Object.hash(runtimeType,_this.model,_this.allBots);
}

@override
String toString() {
  final _this = this as SetBotToolModelRequest;
  return 'SetBotToolModelRequest(model: ${_this.model}, allBots: ${_this.allBots})';
}


}

/// @nodoc
abstract mixin class $SetBotToolModelRequestCopyWith<$Res>  {
  factory $SetBotToolModelRequestCopyWith(SetBotToolModelRequest value, $Res Function(SetBotToolModelRequest) _then) = _$SetBotToolModelRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String model,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? allBots
});




}
/// @nodoc
class _$SetBotToolModelRequestCopyWithImpl<$Res>
    implements $SetBotToolModelRequestCopyWith<$Res> {
  _$SetBotToolModelRequestCopyWithImpl(this._self, this._then);

  final SetBotToolModelRequest _self;
  final $Res Function(SetBotToolModelRequest) _then;

/// Create a copy of SetBotToolModelRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? model = null,Object? allBots = freezed,}) {
  return _then(SetBotToolModelRequest(
model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,allBots: freezed == allBots ? _self.allBots : allBots // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [SetBotToolModelRequest].
extension SetBotToolModelRequestPatterns on SetBotToolModelRequest {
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
