// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'messaging_saved.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MessagingSaved {


/// Create a copy of MessagingSaved
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MessagingSavedCopyWith<MessagingSaved> get copyWith => _$MessagingSavedCopyWithImpl<MessagingSaved>(this as MessagingSaved, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MessagingSaved;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MessagingSaved&&(identical(other.restartNeeded, _this.restartNeeded) || other.restartNeeded == _this.restartNeeded)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.detail, _this.detail) || other.detail == _this.detail)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as MessagingSaved;
  return Object.hash(runtimeType,_this.restartNeeded,_this.state,_this.detail,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as MessagingSaved;
  return 'MessagingSaved(restartNeeded: ${_this.restartNeeded}, state: ${_this.state}, detail: ${_this.detail}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $MessagingSavedCopyWith<$Res>  {
  factory $MessagingSavedCopyWith(MessagingSaved value, $Res Function(MessagingSaved) _then) = _$MessagingSavedCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool restartNeeded,@JsonKey(required: true) String? state,@JsonKey(required: true) String? detail,@JsonKey(readValue: MessagingSaved._extras, fromJson: MessagingSaved._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$MessagingSavedCopyWithImpl<$Res>
    implements $MessagingSavedCopyWith<$Res> {
  _$MessagingSavedCopyWithImpl(this._self, this._then);

  final MessagingSaved _self;
  final $Res Function(MessagingSaved) _then;

/// Create a copy of MessagingSaved
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? restartNeeded = null,Object? state = freezed,Object? detail = freezed,Object? additionalProperties = null,}) {
  return _then(MessagingSaved(
restartNeeded: null == restartNeeded ? _self.restartNeeded : restartNeeded // ignore: cast_nullable_to_non_nullable
as bool,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,detail: freezed == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [MessagingSaved].
extension MessagingSavedPatterns on MessagingSaved {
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
