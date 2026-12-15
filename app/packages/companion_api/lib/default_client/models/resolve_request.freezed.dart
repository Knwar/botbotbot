// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'resolve_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ResolveRequest {


/// Create a copy of ResolveRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ResolveRequestCopyWith<ResolveRequest> get copyWith => _$ResolveRequestCopyWithImpl<ResolveRequest>(this as ResolveRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ResolveRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ResolveRequest&&(identical(other.choice, _this.choice) || other.choice == _this.choice)&&(identical(other.answer, _this.answer) || other.answer == _this.answer)&&(identical(other.choiceId, _this.choiceId) || other.choiceId == _this.choiceId)&&(identical(other.dismiss, _this.dismiss) || other.dismiss == _this.dismiss));
}


@override
int get hashCode {
  final _this = this as ResolveRequest;
  return Object.hash(runtimeType,_this.choice,_this.answer,_this.choiceId,_this.dismiss);
}

@override
String toString() {
  final _this = this as ResolveRequest;
  return 'ResolveRequest(choice: ${_this.choice}, answer: ${_this.answer}, choiceId: ${_this.choiceId}, dismiss: ${_this.dismiss})';
}


}

/// @nodoc
abstract mixin class $ResolveRequestCopyWith<$Res>  {
  factory $ResolveRequestCopyWith(ResolveRequest value, $Res Function(ResolveRequest) _then) = _$ResolveRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ResolveRequest._read_choice, toJson: ResolveRequest._write_choice) ResolveRequestChoice? choice,@JsonKey(disallowNullValue: true, includeIfNull: false) String? answer,@JsonKey(disallowNullValue: true, includeIfNull: false) String? choiceId,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ResolveRequest._read_dismiss, toJson: ResolveRequest._write_dismiss) ResolveRequestDismiss? dismiss
});




}
/// @nodoc
class _$ResolveRequestCopyWithImpl<$Res>
    implements $ResolveRequestCopyWith<$Res> {
  _$ResolveRequestCopyWithImpl(this._self, this._then);

  final ResolveRequest _self;
  final $Res Function(ResolveRequest) _then;

/// Create a copy of ResolveRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? choice = freezed,Object? answer = freezed,Object? choiceId = freezed,Object? dismiss = freezed,}) {
  return _then(ResolveRequest(
choice: freezed == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as ResolveRequestChoice?,answer: freezed == answer ? _self.answer : answer // ignore: cast_nullable_to_non_nullable
as String?,choiceId: freezed == choiceId ? _self.choiceId : choiceId // ignore: cast_nullable_to_non_nullable
as String?,dismiss: freezed == dismiss ? _self.dismiss : dismiss // ignore: cast_nullable_to_non_nullable
as ResolveRequestDismiss?,
  ));
}

}


/// Adds pattern-matching-related methods to [ResolveRequest].
extension ResolveRequestPatterns on ResolveRequest {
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
