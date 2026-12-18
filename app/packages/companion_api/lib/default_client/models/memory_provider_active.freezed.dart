// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'memory_provider_active.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MemoryProviderActive {


/// Create a copy of MemoryProviderActive
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MemoryProviderActiveCopyWith<MemoryProviderActive> get copyWith => _$MemoryProviderActiveCopyWithImpl<MemoryProviderActive>(this as MemoryProviderActive, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MemoryProviderActive;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MemoryProviderActive&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.restartRequired, _this.restartRequired) || other.restartRequired == _this.restartRequired)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MemoryProviderActive;
  return Object.hash(runtimeType,_this.active,_this.restartRequired,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MemoryProviderActive;
  return 'MemoryProviderActive(active: ${_this.active}, restartRequired: ${_this.restartRequired}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MemoryProviderActiveCopyWith<$Res>  {
  factory $MemoryProviderActiveCopyWith(MemoryProviderActive value, $Res Function(MemoryProviderActive) _then) = _$MemoryProviderActiveCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String active,@JsonKey(required: true, disallowNullValue: true) bool restartRequired,@JsonKey(readValue: MemoryProviderActive._extras, fromJson: MemoryProviderActive._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MemoryProviderActiveCopyWithImpl<$Res>
    implements $MemoryProviderActiveCopyWith<$Res> {
  _$MemoryProviderActiveCopyWithImpl(this._self, this._then);

  final MemoryProviderActive _self;
  final $Res Function(MemoryProviderActive) _then;

/// Create a copy of MemoryProviderActive
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? active = null,Object? restartRequired = null,Object? additionalProperties = null,}) {
  return _then(MemoryProviderActive(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as String,restartRequired: null == restartRequired ? _self.restartRequired : restartRequired // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MemoryProviderActive].
extension MemoryProviderActivePatterns on MemoryProviderActive {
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
