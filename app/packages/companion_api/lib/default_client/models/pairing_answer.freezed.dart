// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pairing_answer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PairingAnswer {


/// Create a copy of PairingAnswer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PairingAnswerCopyWith<PairingAnswer> get copyWith => _$PairingAnswerCopyWithImpl<PairingAnswer>(this as PairingAnswer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PairingAnswer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PairingAnswer&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.requestId, _this.requestId) || other.requestId == _this.requestId));
}


@override
int get hashCode {
  final _this = this as PairingAnswer;
  return Object.hash(runtimeType,_this.platform,_this.requestId);
}

@override
String toString() {
  final _this = this as PairingAnswer;
  return 'PairingAnswer(platform: ${_this.platform}, requestId: ${_this.requestId})';
}


}

/// @nodoc
abstract mixin class $PairingAnswerCopyWith<$Res>  {
  factory $PairingAnswerCopyWith(PairingAnswer value, $Res Function(PairingAnswer) _then) = _$PairingAnswerCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String platform,@JsonKey(required: true, disallowNullValue: true) String requestId
});




}
/// @nodoc
class _$PairingAnswerCopyWithImpl<$Res>
    implements $PairingAnswerCopyWith<$Res> {
  _$PairingAnswerCopyWithImpl(this._self, this._then);

  final PairingAnswer _self;
  final $Res Function(PairingAnswer) _then;

/// Create a copy of PairingAnswer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? platform = null,Object? requestId = null,}) {
  return _then(PairingAnswer(
platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as String,requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PairingAnswer].
extension PairingAnswerPatterns on PairingAnswer {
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
