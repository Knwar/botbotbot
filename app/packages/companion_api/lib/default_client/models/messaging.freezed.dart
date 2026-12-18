// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'messaging.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Messaging {


/// Create a copy of Messaging
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MessagingCopyWith<Messaging> get copyWith => _$MessagingCopyWithImpl<Messaging>(this as Messaging, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Messaging;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Messaging&&(identical(other.gatewayRunning, _this.gatewayRunning) || other.gatewayRunning == _this.gatewayRunning)&&const DeepCollectionEquality().equals(other.platforms, _this.platforms)&&const DeepCollectionEquality().equals(other.available, _this.available)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Messaging;
  return Object.hash(runtimeType,_this.gatewayRunning,const DeepCollectionEquality().hash(_this.platforms),const DeepCollectionEquality().hash(_this.available),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as Messaging;
  return 'Messaging(gatewayRunning: ${_this.gatewayRunning}, platforms: ${_this.platforms}, available: ${_this.available}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MessagingCopyWith<$Res>  {
  factory $MessagingCopyWith(Messaging value, $Res Function(Messaging) _then) = _$MessagingCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool gatewayRunning,@JsonKey(required: true, disallowNullValue: true) List<MessagingPlatform> platforms,@JsonKey(required: true, disallowNullValue: true) List<MessagingCatalogEntry> available,@JsonKey(readValue: Messaging._extras, fromJson: Messaging._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MessagingCopyWithImpl<$Res>
    implements $MessagingCopyWith<$Res> {
  _$MessagingCopyWithImpl(this._self, this._then);

  final Messaging _self;
  final $Res Function(Messaging) _then;

/// Create a copy of Messaging
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? gatewayRunning = null,Object? platforms = null,Object? available = null,Object? additionalProperties = null,}) {
  return _then(Messaging(
gatewayRunning: null == gatewayRunning ? _self.gatewayRunning : gatewayRunning // ignore: cast_nullable_to_non_nullable
as bool,platforms: null == platforms ? _self.platforms : platforms // ignore: cast_nullable_to_non_nullable
as List<MessagingPlatform>,available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as List<MessagingCatalogEntry>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [Messaging].
extension MessagingPatterns on Messaging {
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
