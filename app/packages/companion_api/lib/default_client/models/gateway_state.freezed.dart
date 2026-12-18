// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'gateway_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GatewayState {


/// Create a copy of GatewayState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GatewayStateCopyWith<GatewayState> get copyWith => _$GatewayStateCopyWithImpl<GatewayState>(this as GatewayState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GatewayState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GatewayState&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.running, _this.running) || other.running == _this.running)&&(identical(other.activeSessions, _this.activeSessions) || other.activeSessions == _this.activeSessions)&&const DeepCollectionEquality().equals(other.platforms, _this.platforms)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as GatewayState;
  return Object.hash(runtimeType,_this.state,_this.running,_this.activeSessions,const DeepCollectionEquality().hash(_this.platforms),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as GatewayState;
  return 'GatewayState(state: ${_this.state}, running: ${_this.running}, activeSessions: ${_this.activeSessions}, platforms: ${_this.platforms}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $GatewayStateCopyWith<$Res>  {
  factory $GatewayStateCopyWith(GatewayState value, $Res Function(GatewayState) _then) = _$GatewayStateCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String state,@JsonKey(required: true, disallowNullValue: true) bool running,@JsonKey(required: true, disallowNullValue: true, fromJson: GatewayState._read_activeSessions, toJson: GatewayState._write_activeSessions) int activeSessions,@JsonKey(required: true, disallowNullValue: true) List<GatewayPlatform> platforms,@JsonKey(readValue: GatewayState._extras, fromJson: GatewayState._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$GatewayStateCopyWithImpl<$Res>
    implements $GatewayStateCopyWith<$Res> {
  _$GatewayStateCopyWithImpl(this._self, this._then);

  final GatewayState _self;
  final $Res Function(GatewayState) _then;

/// Create a copy of GatewayState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? state = null,Object? running = null,Object? activeSessions = null,Object? platforms = null,Object? additionalProperties = null,}) {
  return _then(GatewayState(
state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,running: null == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as bool,activeSessions: null == activeSessions ? _self.activeSessions : activeSessions // ignore: cast_nullable_to_non_nullable
as int,platforms: null == platforms ? _self.platforms : platforms // ignore: cast_nullable_to_non_nullable
as List<GatewayPlatform>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [GatewayState].
extension GatewayStatePatterns on GatewayState {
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
