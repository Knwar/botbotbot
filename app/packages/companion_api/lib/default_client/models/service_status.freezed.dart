// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'service_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ServiceStatus {


/// Create a copy of ServiceStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ServiceStatusCopyWith<ServiceStatus> get copyWith => _$ServiceStatusCopyWithImpl<ServiceStatus>(this as ServiceStatus, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ServiceStatus;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ServiceStatus&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.companionVersion, _this.companionVersion) || other.companionVersion == _this.companionVersion)&&(identical(other.hermesReachable, _this.hermesReachable) || other.hermesReachable == _this.hermesReachable)&&(identical(other.hermesVersionChecked, _this.hermesVersionChecked) || other.hermesVersionChecked == _this.hermesVersionChecked));
}


@override
int get hashCode {
  final _this = this as ServiceStatus;
  return Object.hash(runtimeType,_this.status,_this.companionVersion,_this.hermesReachable,_this.hermesVersionChecked);
}

@override
String toString() {
  final _this = this as ServiceStatus;
  return 'ServiceStatus(status: ${_this.status}, companionVersion: ${_this.companionVersion}, hermesReachable: ${_this.hermesReachable}, hermesVersionChecked: ${_this.hermesVersionChecked})';
}


}

/// @nodoc
abstract mixin class $ServiceStatusCopyWith<$Res>  {
  factory $ServiceStatusCopyWith(ServiceStatus value, $Res Function(ServiceStatus) _then) = _$ServiceStatusCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true, fromJson: ServiceStatus._read_status, toJson: ServiceStatus._write_status) ServiceStatusStatus status,@JsonKey(required: true, disallowNullValue: true) String companionVersion,@JsonKey(required: true, disallowNullValue: true) bool hermesReachable,@JsonKey(required: true, disallowNullValue: true) bool hermesVersionChecked
});




}
/// @nodoc
class _$ServiceStatusCopyWithImpl<$Res>
    implements $ServiceStatusCopyWith<$Res> {
  _$ServiceStatusCopyWithImpl(this._self, this._then);

  final ServiceStatus _self;
  final $Res Function(ServiceStatus) _then;

/// Create a copy of ServiceStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? companionVersion = null,Object? hermesReachable = null,Object? hermesVersionChecked = null,}) {
  return _then(ServiceStatus(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ServiceStatusStatus,companionVersion: null == companionVersion ? _self.companionVersion : companionVersion // ignore: cast_nullable_to_non_nullable
as String,hermesReachable: null == hermesReachable ? _self.hermesReachable : hermesReachable // ignore: cast_nullable_to_non_nullable
as bool,hermesVersionChecked: null == hermesVersionChecked ? _self.hermesVersionChecked : hermesVersionChecked // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ServiceStatus].
extension ServiceStatusPatterns on ServiceStatus {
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
