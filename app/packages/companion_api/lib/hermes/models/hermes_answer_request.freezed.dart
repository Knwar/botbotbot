// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hermes_answer_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HermesAnswerRequest {


/// Create a copy of HermesAnswerRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HermesAnswerRequestCopyWith<HermesAnswerRequest> get copyWith => _$HermesAnswerRequestCopyWithImpl<HermesAnswerRequest>(this as HermesAnswerRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HermesAnswerRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HermesAnswerRequest&&(identical(other.promptId, _this.promptId) || other.promptId == _this.promptId)&&(identical(other.executionGeneration, _this.executionGeneration) || other.executionGeneration == _this.executionGeneration)&&(identical(other.choice, _this.choice) || other.choice == _this.choice)&&(identical(other.answer, _this.answer) || other.answer == _this.answer)&&(identical(other.choiceId, _this.choiceId) || other.choiceId == _this.choiceId)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as HermesAnswerRequest;
  return Object.hash(runtimeType,_this.promptId,_this.executionGeneration,_this.choice,_this.answer,_this.choiceId,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as HermesAnswerRequest;
  return 'HermesAnswerRequest(promptId: ${_this.promptId}, executionGeneration: ${_this.executionGeneration}, choice: ${_this.choice}, answer: ${_this.answer}, choiceId: ${_this.choiceId}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $HermesAnswerRequestCopyWith<$Res>  {
  factory $HermesAnswerRequestCopyWith(HermesAnswerRequest value, $Res Function(HermesAnswerRequest) _then) = _$HermesAnswerRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "prompt_id", required: true, disallowNullValue: true) String promptId,@JsonKey(name: "execution_generation", disallowNullValue: true, includeIfNull: false, fromJson: HermesAnswerRequest._read_executionGeneration, toJson: HermesAnswerRequest._write_executionGeneration) int? executionGeneration,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: HermesAnswerRequest._read_choice, toJson: HermesAnswerRequest._write_choice) HermesAnswerRequestChoice? choice,@JsonKey(disallowNullValue: true, includeIfNull: false) String? answer,@JsonKey(name: "choice_id", disallowNullValue: true, includeIfNull: false) String? choiceId,@JsonKey(readValue: HermesAnswerRequest._extras, fromJson: HermesAnswerRequest._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$HermesAnswerRequestCopyWithImpl<$Res>
    implements $HermesAnswerRequestCopyWith<$Res> {
  _$HermesAnswerRequestCopyWithImpl(this._self, this._then);

  final HermesAnswerRequest _self;
  final $Res Function(HermesAnswerRequest) _then;

/// Create a copy of HermesAnswerRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? promptId = null,Object? executionGeneration = freezed,Object? choice = freezed,Object? answer = freezed,Object? choiceId = freezed,Object? additionalProperties = null,}) {
  return _then(HermesAnswerRequest(
promptId: null == promptId ? _self.promptId : promptId // ignore: cast_nullable_to_non_nullable
as String,executionGeneration: freezed == executionGeneration ? _self.executionGeneration : executionGeneration // ignore: cast_nullable_to_non_nullable
as int?,choice: freezed == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as HermesAnswerRequestChoice?,answer: freezed == answer ? _self.answer : answer // ignore: cast_nullable_to_non_nullable
as String?,choiceId: freezed == choiceId ? _self.choiceId : choiceId // ignore: cast_nullable_to_non_nullable
as String?,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [HermesAnswerRequest].
extension HermesAnswerRequestPatterns on HermesAnswerRequest {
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
