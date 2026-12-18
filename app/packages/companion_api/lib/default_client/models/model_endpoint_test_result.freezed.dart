// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'model_endpoint_test_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ModelEndpointTestResult {


/// Create a copy of ModelEndpointTestResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModelEndpointTestResultCopyWith<ModelEndpointTestResult> get copyWith => _$ModelEndpointTestResultCopyWithImpl<ModelEndpointTestResult>(this as ModelEndpointTestResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ModelEndpointTestResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModelEndpointTestResult&&(identical(other.ok, _this.ok) || other.ok == _this.ok)&&(identical(other.reachable, _this.reachable) || other.reachable == _this.reachable)&&(identical(other.problem, _this.problem) || other.problem == _this.problem)&&(identical(other.message, _this.message) || other.message == _this.message)&&const DeepCollectionEquality().equals(other.models, _this.models)&&(identical(other.baseUrl, _this.baseUrl) || other.baseUrl == _this.baseUrl)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ModelEndpointTestResult;
  return Object.hash(runtimeType,_this.ok,_this.reachable,_this.problem,_this.message,const DeepCollectionEquality().hash(_this.models),_this.baseUrl,const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ModelEndpointTestResult;
  return 'ModelEndpointTestResult(ok: ${_this.ok}, reachable: ${_this.reachable}, problem: ${_this.problem}, message: ${_this.message}, models: ${_this.models}, baseUrl: ${_this.baseUrl}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ModelEndpointTestResultCopyWith<$Res>  {
  factory $ModelEndpointTestResultCopyWith(ModelEndpointTestResult value, $Res Function(ModelEndpointTestResult) _then) = _$ModelEndpointTestResultCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) bool ok,@JsonKey(required: true, disallowNullValue: true) bool reachable,@JsonKey(required: true, fromJson: ModelEndpointTestResult._read_problem, toJson: ModelEndpointTestResult._write_problem) ModelEndpointTestResultProblem? problem,@JsonKey(required: true) String? message,@JsonKey(required: true, disallowNullValue: true) List<String> models,@JsonKey(required: true, disallowNullValue: true) String baseUrl,@JsonKey(readValue: ModelEndpointTestResult._extras, fromJson: ModelEndpointTestResult._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ModelEndpointTestResultCopyWithImpl<$Res>
    implements $ModelEndpointTestResultCopyWith<$Res> {
  _$ModelEndpointTestResultCopyWithImpl(this._self, this._then);

  final ModelEndpointTestResult _self;
  final $Res Function(ModelEndpointTestResult) _then;

/// Create a copy of ModelEndpointTestResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ok = null,Object? reachable = null,Object? problem = freezed,Object? message = freezed,Object? models = null,Object? baseUrl = null,Object? additionalProperties = null,}) {
  return _then(ModelEndpointTestResult(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,reachable: null == reachable ? _self.reachable : reachable // ignore: cast_nullable_to_non_nullable
as bool,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as ModelEndpointTestResultProblem?,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,models: null == models ? _self.models : models // ignore: cast_nullable_to_non_nullable
as List<String>,baseUrl: null == baseUrl ? _self.baseUrl : baseUrl // ignore: cast_nullable_to_non_nullable
as String,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ModelEndpointTestResult].
extension ModelEndpointTestResultPatterns on ModelEndpointTestResult {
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
