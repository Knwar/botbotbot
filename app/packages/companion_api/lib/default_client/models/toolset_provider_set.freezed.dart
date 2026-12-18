// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'toolset_provider_set.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ToolsetProviderSet {


/// Create a copy of ToolsetProviderSet
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ToolsetProviderSetCopyWith<ToolsetProviderSet> get copyWith => _$ToolsetProviderSetCopyWithImpl<ToolsetProviderSet>(this as ToolsetProviderSet, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ToolsetProviderSet;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ToolsetProviderSet&&(identical(other.provider, _this.provider) || other.provider == _this.provider)&&(identical(other.needsSubscription, _this.needsSubscription) || other.needsSubscription == _this.needsSubscription)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ToolsetProviderSet;
  return Object.hash(runtimeType,_this.provider,_this.needsSubscription,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ToolsetProviderSet;
  return 'ToolsetProviderSet(provider: ${_this.provider}, needsSubscription: ${_this.needsSubscription}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ToolsetProviderSetCopyWith<$Res>  {
  factory $ToolsetProviderSetCopyWith(ToolsetProviderSet value, $Res Function(ToolsetProviderSet) _then) = _$ToolsetProviderSetCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String provider,@JsonKey(required: true, disallowNullValue: true) bool needsSubscription,@JsonKey(readValue: ToolsetProviderSet._extras, fromJson: ToolsetProviderSet._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ToolsetProviderSetCopyWithImpl<$Res>
    implements $ToolsetProviderSetCopyWith<$Res> {
  _$ToolsetProviderSetCopyWithImpl(this._self, this._then);

  final ToolsetProviderSet _self;
  final $Res Function(ToolsetProviderSet) _then;

/// Create a copy of ToolsetProviderSet
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? provider = null,Object? needsSubscription = null,Object? additionalProperties = null,}) {
  return _then(ToolsetProviderSet(
provider: null == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String,needsSubscription: null == needsSubscription ? _self.needsSubscription : needsSubscription // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ToolsetProviderSet].
extension ToolsetProviderSetPatterns on ToolsetProviderSet {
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
