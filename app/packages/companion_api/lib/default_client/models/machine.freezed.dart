// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'machine.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Machine {


/// Create a copy of Machine
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MachineCopyWith<Machine> get copyWith => _$MachineCopyWithImpl<Machine>(this as Machine, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Machine;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Machine&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.hermesVersion, _this.hermesVersion) || other.hermesVersion == _this.hermesVersion)&&(identical(other.overall, _this.overall) || other.overall == _this.overall)&&(identical(other.gateway, _this.gateway) || other.gateway == _this.gateway)&&(identical(other.scheduler, _this.scheduler) || other.scheduler == _this.scheduler)&&(identical(other.health, _this.health) || other.health == _this.health)&&(identical(other.memoryPressure, _this.memoryPressure) || other.memoryPressure == _this.memoryPressure)&&(identical(other.diskPressure, _this.diskPressure) || other.diskPressure == _this.diskPressure)&&(identical(other.bots, _this.bots) || other.bots == _this.bots)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Machine;
  return Object.hash(runtimeType,_this.name,_this.hermesVersion,_this.overall,_this.gateway,_this.scheduler,_this.health,_this.memoryPressure,_this.diskPressure,_this.bots,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as Machine;
  return 'Machine(name: ${_this.name}, hermesVersion: ${_this.hermesVersion}, overall: ${_this.overall}, gateway: ${_this.gateway}, scheduler: ${_this.scheduler}, health: ${_this.health}, memoryPressure: ${_this.memoryPressure}, diskPressure: ${_this.diskPressure}, bots: ${_this.bots}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MachineCopyWith<$Res>  {
  factory $MachineCopyWith(Machine value, $Res Function(Machine) _then) = _$MachineCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String hermesVersion,@JsonKey(required: true, disallowNullValue: true) String overall,@JsonKey(required: true, disallowNullValue: true) GatewayState gateway,@JsonKey(required: true, disallowNullValue: true) Scheduler scheduler,@JsonKey(required: true, disallowNullValue: true) HealthCheck health,@JsonKey(required: true) String? memoryPressure,@JsonKey(required: true) String? diskPressure,@JsonKey(required: true, disallowNullValue: true, fromJson: Machine._read_bots, toJson: Machine._write_bots) int bots,@JsonKey(readValue: Machine._extras, fromJson: Machine._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$GatewayStateCopyWith<$Res> get gateway;$SchedulerCopyWith<$Res> get scheduler;$HealthCheckCopyWith<$Res> get health;

}
/// @nodoc
class _$MachineCopyWithImpl<$Res>
    implements $MachineCopyWith<$Res> {
  _$MachineCopyWithImpl(this._self, this._then);

  final Machine _self;
  final $Res Function(Machine) _then;

/// Create a copy of Machine
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? hermesVersion = null,Object? overall = null,Object? gateway = null,Object? scheduler = null,Object? health = null,Object? memoryPressure = freezed,Object? diskPressure = freezed,Object? bots = null,Object? additionalProperties = null,}) {
  return _then(Machine(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hermesVersion: null == hermesVersion ? _self.hermesVersion : hermesVersion // ignore: cast_nullable_to_non_nullable
as String,overall: null == overall ? _self.overall : overall // ignore: cast_nullable_to_non_nullable
as String,gateway: null == gateway ? _self.gateway : gateway // ignore: cast_nullable_to_non_nullable
as GatewayState,scheduler: null == scheduler ? _self.scheduler : scheduler // ignore: cast_nullable_to_non_nullable
as Scheduler,health: null == health ? _self.health : health // ignore: cast_nullable_to_non_nullable
as HealthCheck,memoryPressure: freezed == memoryPressure ? _self.memoryPressure : memoryPressure // ignore: cast_nullable_to_non_nullable
as String?,diskPressure: freezed == diskPressure ? _self.diskPressure : diskPressure // ignore: cast_nullable_to_non_nullable
as String?,bots: null == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as int,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of Machine
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GatewayStateCopyWith<$Res> get gateway {
  
  return $GatewayStateCopyWith<$Res>(_self.gateway, (value) {
    return _then(_self.copyWith(gateway: value));
  });
}/// Create a copy of Machine
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SchedulerCopyWith<$Res> get scheduler {
  
  return $SchedulerCopyWith<$Res>(_self.scheduler, (value) {
    return _then(_self.copyWith(scheduler: value));
  });
}/// Create a copy of Machine
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HealthCheckCopyWith<$Res> get health {
  
  return $HealthCheckCopyWith<$Res>(_self.health, (value) {
    return _then(_self.copyWith(health: value));
  });
}
}


/// Adds pattern-matching-related methods to [Machine].
extension MachinePatterns on Machine {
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
