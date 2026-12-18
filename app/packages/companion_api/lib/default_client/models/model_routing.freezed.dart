// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'model_routing.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ModelRouting {


/// Create a copy of ModelRouting
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModelRoutingCopyWith<ModelRouting> get copyWith => _$ModelRoutingCopyWithImpl<ModelRouting>(this as ModelRouting, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ModelRouting;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModelRouting&&(identical(other.bot, _this.bot) || other.bot == _this.bot)&&const DeepCollectionEquality().equals(other.fallbacks, _this.fallbacks)&&(identical(other.routing, _this.routing) || other.routing == _this.routing)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ModelRouting;
  return Object.hash(runtimeType,_this.bot,const DeepCollectionEquality().hash(_this.fallbacks),_this.routing,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ModelRouting;
  return 'ModelRouting(bot: ${_this.bot}, fallbacks: ${_this.fallbacks}, routing: ${_this.routing}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ModelRoutingCopyWith<$Res>  {
  factory $ModelRoutingCopyWith(ModelRouting value, $Res Function(ModelRouting) _then) = _$ModelRoutingCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String bot,@JsonKey(required: true, disallowNullValue: true) List<FallbackEntry> fallbacks,@JsonKey(required: true, disallowNullValue: true) ProviderRouting routing,@JsonKey(readValue: ModelRouting._extras, fromJson: ModelRouting._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$ProviderRoutingCopyWith<$Res> get routing;

}
/// @nodoc
class _$ModelRoutingCopyWithImpl<$Res>
    implements $ModelRoutingCopyWith<$Res> {
  _$ModelRoutingCopyWithImpl(this._self, this._then);

  final ModelRouting _self;
  final $Res Function(ModelRouting) _then;

/// Create a copy of ModelRouting
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bot = null,Object? fallbacks = null,Object? routing = null,Object? additionalProperties = null,}) {
  return _then(ModelRouting(
bot: null == bot ? _self.bot : bot // ignore: cast_nullable_to_non_nullable
as String,fallbacks: null == fallbacks ? _self.fallbacks : fallbacks // ignore: cast_nullable_to_non_nullable
as List<FallbackEntry>,routing: null == routing ? _self.routing : routing // ignore: cast_nullable_to_non_nullable
as ProviderRouting,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of ModelRouting
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProviderRoutingCopyWith<$Res> get routing {
  
  return $ProviderRoutingCopyWith<$Res>(_self.routing, (value) {
    return _then(_self.copyWith(routing: value));
  });
}
}


/// Adds pattern-matching-related methods to [ModelRouting].
extension ModelRoutingPatterns on ModelRouting {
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
