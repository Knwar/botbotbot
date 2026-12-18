// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'provider_routing_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProviderRoutingUpdate {


/// Create a copy of ProviderRoutingUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProviderRoutingUpdateCopyWith<ProviderRoutingUpdate> get copyWith => _$ProviderRoutingUpdateCopyWithImpl<ProviderRoutingUpdate>(this as ProviderRoutingUpdate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProviderRoutingUpdate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProviderRoutingUpdate&&(identical(other.sort, _this.sort) || other.sort == _this.sort)&&const DeepCollectionEquality().equals(other.only, _this.only)&&const DeepCollectionEquality().equals(other.ignore, _this.ignore)&&const DeepCollectionEquality().equals(other.order, _this.order)&&(identical(other.requireParameters, _this.requireParameters) || other.requireParameters == _this.requireParameters)&&(identical(other.denyDataCollection, _this.denyDataCollection) || other.denyDataCollection == _this.denyDataCollection)&&const DeepCollectionEquality().equals(other.bots, _this.bots));
}


@override
int get hashCode {
  final _this = this as ProviderRoutingUpdate;
  return Object.hash(runtimeType,_this.sort,const DeepCollectionEquality().hash(_this.only),const DeepCollectionEquality().hash(_this.ignore),const DeepCollectionEquality().hash(_this.order),_this.requireParameters,_this.denyDataCollection,const DeepCollectionEquality().hash(_this.bots));
}

@override
String toString() {
  final _this = this as ProviderRoutingUpdate;
  return 'ProviderRoutingUpdate(sort: ${_this.sort}, only: ${_this.only}, ignore: ${_this.ignore}, order: ${_this.order}, requireParameters: ${_this.requireParameters}, denyDataCollection: ${_this.denyDataCollection}, bots: ${_this.bots})';
}


}

/// @nodoc
abstract mixin class $ProviderRoutingUpdateCopyWith<$Res>  {
  factory $ProviderRoutingUpdateCopyWith(ProviderRoutingUpdate value, $Res Function(ProviderRoutingUpdate) _then) = _$ProviderRoutingUpdateCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? sort,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? only,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? ignore,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? order,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? requireParameters,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? denyDataCollection,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? bots
});




}
/// @nodoc
class _$ProviderRoutingUpdateCopyWithImpl<$Res>
    implements $ProviderRoutingUpdateCopyWith<$Res> {
  _$ProviderRoutingUpdateCopyWithImpl(this._self, this._then);

  final ProviderRoutingUpdate _self;
  final $Res Function(ProviderRoutingUpdate) _then;

/// Create a copy of ProviderRoutingUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sort = freezed,Object? only = freezed,Object? ignore = freezed,Object? order = freezed,Object? requireParameters = freezed,Object? denyDataCollection = freezed,Object? bots = freezed,}) {
  return _then(ProviderRoutingUpdate(
sort: freezed == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as String?,only: freezed == only ? _self.only : only // ignore: cast_nullable_to_non_nullable
as List<String>?,ignore: freezed == ignore ? _self.ignore : ignore // ignore: cast_nullable_to_non_nullable
as List<String>?,order: freezed == order ? _self.order : order // ignore: cast_nullable_to_non_nullable
as List<String>?,requireParameters: freezed == requireParameters ? _self.requireParameters : requireParameters // ignore: cast_nullable_to_non_nullable
as bool?,denyDataCollection: freezed == denyDataCollection ? _self.denyDataCollection : denyDataCollection // ignore: cast_nullable_to_non_nullable
as bool?,bots: freezed == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as List<String>?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProviderRoutingUpdate].
extension ProviderRoutingUpdatePatterns on ProviderRoutingUpdate {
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
