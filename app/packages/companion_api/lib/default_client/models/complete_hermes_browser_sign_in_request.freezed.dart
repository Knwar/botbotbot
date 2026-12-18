// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'complete_hermes_browser_sign_in_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CompleteHermesBrowserSignInRequest {


/// Create a copy of CompleteHermesBrowserSignInRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompleteHermesBrowserSignInRequestCopyWith<CompleteHermesBrowserSignInRequest> get copyWith => _$CompleteHermesBrowserSignInRequestCopyWithImpl<CompleteHermesBrowserSignInRequest>(this as CompleteHermesBrowserSignInRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CompleteHermesBrowserSignInRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompleteHermesBrowserSignInRequest&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.state, _this.state) || other.state == _this.state));
}


@override
int get hashCode {
  final _this = this as CompleteHermesBrowserSignInRequest;
  return Object.hash(runtimeType,_this.code,_this.state);
}

@override
String toString() {
  final _this = this as CompleteHermesBrowserSignInRequest;
  return 'CompleteHermesBrowserSignInRequest(code: ${_this.code}, state: ${_this.state})';
}


}

/// @nodoc
abstract mixin class $CompleteHermesBrowserSignInRequestCopyWith<$Res>  {
  factory $CompleteHermesBrowserSignInRequestCopyWith(CompleteHermesBrowserSignInRequest value, $Res Function(CompleteHermesBrowserSignInRequest) _then) = _$CompleteHermesBrowserSignInRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String code,@JsonKey(required: true, disallowNullValue: true) String state
});




}
/// @nodoc
class _$CompleteHermesBrowserSignInRequestCopyWithImpl<$Res>
    implements $CompleteHermesBrowserSignInRequestCopyWith<$Res> {
  _$CompleteHermesBrowserSignInRequestCopyWithImpl(this._self, this._then);

  final CompleteHermesBrowserSignInRequest _self;
  final $Res Function(CompleteHermesBrowserSignInRequest) _then;

/// Create a copy of CompleteHermesBrowserSignInRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? state = null,}) {
  return _then(CompleteHermesBrowserSignInRequest(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CompleteHermesBrowserSignInRequest].
extension CompleteHermesBrowserSignInRequestPatterns on CompleteHermesBrowserSignInRequest {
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
