// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'capabilities_hermes_tested_range.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CapabilitiesHermesTestedRange {


/// Create a copy of CapabilitiesHermesTestedRange
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CapabilitiesHermesTestedRangeCopyWith<CapabilitiesHermesTestedRange> get copyWith => _$CapabilitiesHermesTestedRangeCopyWithImpl<CapabilitiesHermesTestedRange>(this as CapabilitiesHermesTestedRange, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CapabilitiesHermesTestedRange;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CapabilitiesHermesTestedRange&&(identical(other.min, _this.min) || other.min == _this.min)&&(identical(other.max, _this.max) || other.max == _this.max)&&(identical(other.provisional, _this.provisional) || other.provisional == _this.provisional)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CapabilitiesHermesTestedRange;
  return Object.hash(runtimeType,_this.min,_this.max,_this.provisional,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CapabilitiesHermesTestedRange;
  return 'CapabilitiesHermesTestedRange(min: ${_this.min}, max: ${_this.max}, provisional: ${_this.provisional}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CapabilitiesHermesTestedRangeCopyWith<$Res>  {
  factory $CapabilitiesHermesTestedRangeCopyWith(CapabilitiesHermesTestedRange value, $Res Function(CapabilitiesHermesTestedRange) _then) = _$CapabilitiesHermesTestedRangeCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String min,@JsonKey(required: true, disallowNullValue: true) String max,@JsonKey(required: true, disallowNullValue: true) bool provisional,@JsonKey(readValue: CapabilitiesHermesTestedRange._extras, fromJson: CapabilitiesHermesTestedRange._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$CapabilitiesHermesTestedRangeCopyWithImpl<$Res>
    implements $CapabilitiesHermesTestedRangeCopyWith<$Res> {
  _$CapabilitiesHermesTestedRangeCopyWithImpl(this._self, this._then);

  final CapabilitiesHermesTestedRange _self;
  final $Res Function(CapabilitiesHermesTestedRange) _then;

/// Create a copy of CapabilitiesHermesTestedRange
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? min = null,Object? max = null,Object? provisional = null,Object? additionalProperties = null,}) {
  return _then(CapabilitiesHermesTestedRange(
min: null == min ? _self.min : min // ignore: cast_nullable_to_non_nullable
as String,max: null == max ? _self.max : max // ignore: cast_nullable_to_non_nullable
as String,provisional: null == provisional ? _self.provisional : provisional // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [CapabilitiesHermesTestedRange].
extension CapabilitiesHermesTestedRangePatterns on CapabilitiesHermesTestedRange {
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
