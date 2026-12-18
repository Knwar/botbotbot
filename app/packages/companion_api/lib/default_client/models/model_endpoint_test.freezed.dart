// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'model_endpoint_test.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ModelEndpointTest {


/// Create a copy of ModelEndpointTest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModelEndpointTestCopyWith<ModelEndpointTest> get copyWith => _$ModelEndpointTestCopyWithImpl<ModelEndpointTest>(this as ModelEndpointTest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ModelEndpointTest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModelEndpointTest&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.baseUrl, _this.baseUrl) || other.baseUrl == _this.baseUrl)&&(identical(other.apiKey, _this.apiKey) || other.apiKey == _this.apiKey)&&(identical(other.apiMode, _this.apiMode) || other.apiMode == _this.apiMode)&&(identical(other.model, _this.model) || other.model == _this.model));
}


@override
int get hashCode {
  final _this = this as ModelEndpointTest;
  return Object.hash(runtimeType,_this.id,_this.baseUrl,_this.apiKey,_this.apiMode,_this.model);
}

@override
String toString() {
  final _this = this as ModelEndpointTest;
  return 'ModelEndpointTest(id: ${_this.id}, baseUrl: ${_this.baseUrl}, apiKey: ${_this.apiKey}, apiMode: ${_this.apiMode}, model: ${_this.model})';
}


}

/// @nodoc
abstract mixin class $ModelEndpointTestCopyWith<$Res>  {
  factory $ModelEndpointTestCopyWith(ModelEndpointTest value, $Res Function(ModelEndpointTest) _then) = _$ModelEndpointTestCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(required: true, disallowNullValue: true) String baseUrl,@JsonKey(includeIfNull: false) String? apiKey,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ModelEndpointTest._read_apiMode, toJson: ModelEndpointTest._write_apiMode) ModelEndpointApiMode? apiMode,@JsonKey(disallowNullValue: true, includeIfNull: false) String? model
});




}
/// @nodoc
class _$ModelEndpointTestCopyWithImpl<$Res>
    implements $ModelEndpointTestCopyWith<$Res> {
  _$ModelEndpointTestCopyWithImpl(this._self, this._then);

  final ModelEndpointTest _self;
  final $Res Function(ModelEndpointTest) _then;

/// Create a copy of ModelEndpointTest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? baseUrl = null,Object? apiKey = freezed,Object? apiMode = freezed,Object? model = freezed,}) {
  return _then(ModelEndpointTest(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,baseUrl: null == baseUrl ? _self.baseUrl : baseUrl // ignore: cast_nullable_to_non_nullable
as String,apiKey: freezed == apiKey ? _self.apiKey : apiKey // ignore: cast_nullable_to_non_nullable
as String?,apiMode: freezed == apiMode ? _self.apiMode : apiMode // ignore: cast_nullable_to_non_nullable
as ModelEndpointApiMode?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ModelEndpointTest].
extension ModelEndpointTestPatterns on ModelEndpointTest {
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
