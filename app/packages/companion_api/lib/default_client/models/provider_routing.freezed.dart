// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'provider_routing.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProviderRouting {


/// Create a copy of ProviderRouting
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProviderRoutingCopyWith<ProviderRouting> get copyWith => _$ProviderRoutingCopyWithImpl<ProviderRouting>(this as ProviderRouting, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProviderRouting;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProviderRouting&&(identical(other.sort, _this.sort) || other.sort == _this.sort)&&const DeepCollectionEquality().equals(other.only, _this.only)&&const DeepCollectionEquality().equals(other.ignore, _this.ignore)&&const DeepCollectionEquality().equals(other.order, _this.order)&&(identical(other.requireParameters, _this.requireParameters) || other.requireParameters == _this.requireParameters)&&(identical(other.denyDataCollection, _this.denyDataCollection) || other.denyDataCollection == _this.denyDataCollection)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ProviderRouting;
  return Object.hash(runtimeType,_this.sort,const DeepCollectionEquality().hash(_this.only),const DeepCollectionEquality().hash(_this.ignore),const DeepCollectionEquality().hash(_this.order),_this.requireParameters,_this.denyDataCollection,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ProviderRouting;
  return 'ProviderRouting(sort: ${_this.sort}, only: ${_this.only}, ignore: ${_this.ignore}, order: ${_this.order}, requireParameters: ${_this.requireParameters}, denyDataCollection: ${_this.denyDataCollection}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ProviderRoutingCopyWith<$Res>  {
  factory $ProviderRoutingCopyWith(ProviderRouting value, $Res Function(ProviderRouting) _then) = _$ProviderRoutingCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String sort,@JsonKey(required: true, disallowNullValue: true) List<String> only,@JsonKey(required: true, disallowNullValue: true) List<String> ignore,@JsonKey(required: true, disallowNullValue: true) List<String> order,@JsonKey(required: true, disallowNullValue: true) bool requireParameters,@JsonKey(required: true, disallowNullValue: true) bool denyDataCollection,@JsonKey(readValue: ProviderRouting._extras, fromJson: ProviderRouting._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ProviderRoutingCopyWithImpl<$Res>
    implements $ProviderRoutingCopyWith<$Res> {
  _$ProviderRoutingCopyWithImpl(this._self, this._then);

  final ProviderRouting _self;
  final $Res Function(ProviderRouting) _then;

/// Create a copy of ProviderRouting
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sort = null,Object? only = null,Object? ignore = null,Object? order = null,Object? requireParameters = null,Object? denyDataCollection = null,Object? additionalProperties = null,}) {
  return _then(ProviderRouting(
sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as String,only: null == only ? _self.only : only // ignore: cast_nullable_to_non_nullable
as List<String>,ignore: null == ignore ? _self.ignore : ignore // ignore: cast_nullable_to_non_nullable
as List<String>,order: null == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as List<String>,requireParameters: null == requireParameters ? _self.requireParameters : requireParameters // ignore: cast_nullable_to_non_nullable
as bool,denyDataCollection: null == denyDataCollection ? _self.denyDataCollection : denyDataCollection // ignore: cast_nullable_to_non_nullable
as bool,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ProviderRouting].
extension ProviderRoutingPatterns on ProviderRouting {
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
