// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'toolset_switched.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ToolsetSwitched {


/// Create a copy of ToolsetSwitched
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ToolsetSwitchedCopyWith<ToolsetSwitched> get copyWith => _$ToolsetSwitchedCopyWithImpl<ToolsetSwitched>(this as ToolsetSwitched, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ToolsetSwitched;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ToolsetSwitched&&(identical(other.enabled, _this.enabled) || other.enabled == _this.enabled)&&(identical(other.postSetupStarted, _this.postSetupStarted) || other.postSetupStarted == _this.postSetupStarted)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ToolsetSwitched;
  return Object.hash(runtimeType,_this.enabled,_this.postSetupStarted,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ToolsetSwitched;
  return 'ToolsetSwitched(enabled: ${_this.enabled}, postSetupStarted: ${_this.postSetupStarted}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ToolsetSwitchedCopyWith<$Res>  {
  factory $ToolsetSwitchedCopyWith(ToolsetSwitched value, $Res Function(ToolsetSwitched) _then) = _$ToolsetSwitchedCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool enabled,@JsonKey(required: true) String? postSetupStarted,@JsonKey(readValue: ToolsetSwitched._extras, fromJson: ToolsetSwitched._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ToolsetSwitchedCopyWithImpl<$Res>
    implements $ToolsetSwitchedCopyWith<$Res> {
  _$ToolsetSwitchedCopyWithImpl(this._self, this._then);

  final ToolsetSwitched _self;
  final $Res Function(ToolsetSwitched) _then;

/// Create a copy of ToolsetSwitched
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = null,Object? postSetupStarted = freezed,Object? additionalProperties = null,}) {
  return _then(ToolsetSwitched(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,postSetupStarted: freezed == postSetupStarted ? _self.postSetupStarted : postSetupStarted // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ToolsetSwitched].
extension ToolsetSwitchedPatterns on ToolsetSwitched {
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
