// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'capabilities_hermes.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CapabilitiesHermes {


/// Create a copy of CapabilitiesHermes
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CapabilitiesHermesCopyWith<CapabilitiesHermes> get copyWith => _$CapabilitiesHermesCopyWithImpl<CapabilitiesHermes>(this as CapabilitiesHermes, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CapabilitiesHermes;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CapabilitiesHermes&&(identical(other.version, _this.version) || other.version == _this.version)&&(identical(other.testedRange, _this.testedRange) || other.testedRange == _this.testedRange)&&(identical(other.inRange, _this.inRange) || other.inRange == _this.inRange)&&(identical(other.standing, _this.standing) || other.standing == _this.standing)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as CapabilitiesHermes;
  return Object.hash(runtimeType,_this.version,_this.testedRange,_this.inRange,_this.standing,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as CapabilitiesHermes;
  return 'CapabilitiesHermes(version: ${_this.version}, testedRange: ${_this.testedRange}, inRange: ${_this.inRange}, standing: ${_this.standing}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $CapabilitiesHermesCopyWith<$Res>  {
  factory $CapabilitiesHermesCopyWith(CapabilitiesHermes value, $Res Function(CapabilitiesHermes) _then) = _$CapabilitiesHermesCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String version,@JsonKey(required: true, disallowNullValue: true) CapabilitiesHermesTestedRange testedRange,@JsonKey(required: true, disallowNullValue: true) bool inRange,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: CapabilitiesHermes._read_standing, toJson: CapabilitiesHermes._write_standing) CapabilitiesHermesStanding? standing,@JsonKey(readValue: CapabilitiesHermes._extras, fromJson: CapabilitiesHermes._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$CapabilitiesHermesTestedRangeCopyWith<$Res> get testedRange;

}
/// @nodoc
class _$CapabilitiesHermesCopyWithImpl<$Res>
    implements $CapabilitiesHermesCopyWith<$Res> {
  _$CapabilitiesHermesCopyWithImpl(this._self, this._then);

  final CapabilitiesHermes _self;
  final $Res Function(CapabilitiesHermes) _then;

/// Create a copy of CapabilitiesHermes
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? version = null,Object? testedRange = null,Object? inRange = null,Object? standing = freezed,Object? additionalProperties = null,}) {
  return _then(CapabilitiesHermes(
version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,testedRange: null == testedRange ? _self.testedRange : testedRange // ignore: cast_nullable_to_non_nullable
as CapabilitiesHermesTestedRange,inRange: null == inRange ? _self.inRange : inRange // ignore: cast_nullable_to_non_nullable
as bool,standing: freezed == standing ? _self.standing : standing // ignore: cast_nullable_to_non_nullable
as CapabilitiesHermesStanding?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of CapabilitiesHermes
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CapabilitiesHermesTestedRangeCopyWith<$Res> get testedRange {
  
  return $CapabilitiesHermesTestedRangeCopyWith<$Res>(_self.testedRange, (value) {
    return _then(_self.copyWith(testedRange: value));
  });
}
}


/// Adds pattern-matching-related methods to [CapabilitiesHermes].
extension CapabilitiesHermesPatterns on CapabilitiesHermes {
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
