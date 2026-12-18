// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'model_endpoint.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ModelEndpoint {


/// Create a copy of ModelEndpoint
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModelEndpointCopyWith<ModelEndpoint> get copyWith => _$ModelEndpointCopyWithImpl<ModelEndpoint>(this as ModelEndpoint, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ModelEndpoint;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModelEndpoint&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.baseUrl, _this.baseUrl) || other.baseUrl == _this.baseUrl)&&(identical(other.model, _this.model) || other.model == _this.model)&&const DeepCollectionEquality().equals(other.models, _this.models)&&(identical(other.apiMode, _this.apiMode) || other.apiMode == _this.apiMode)&&(identical(other.hasApiKey, _this.hasApiKey) || other.hasApiKey == _this.hasApiKey)&&(identical(other.isDefault, _this.isDefault) || other.isDefault == _this.isDefault)&&(identical(other.editable, _this.editable) || other.editable == _this.editable)&&const DeepCollectionEquality().equals(other.bots, _this.bots)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ModelEndpoint;
  return Object.hash(runtimeType,_this.id,_this.name,_this.baseUrl,_this.model,const DeepCollectionEquality().hash(_this.models),_this.apiMode,_this.hasApiKey,_this.isDefault,_this.editable,const DeepCollectionEquality().hash(_this.bots),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ModelEndpoint;
  return 'ModelEndpoint(id: ${_this.id}, name: ${_this.name}, baseUrl: ${_this.baseUrl}, model: ${_this.model}, models: ${_this.models}, apiMode: ${_this.apiMode}, hasApiKey: ${_this.hasApiKey}, isDefault: ${_this.isDefault}, editable: ${_this.editable}, bots: ${_this.bots}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ModelEndpointCopyWith<$Res>  {
  factory $ModelEndpointCopyWith(ModelEndpoint value, $Res Function(ModelEndpoint) _then) = _$ModelEndpointCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String id,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String baseUrl,@JsonKey(required: true, disallowNullValue: true) String model,@JsonKey(required: true, disallowNullValue: true) List<String> models,@JsonKey(required: true, disallowNullValue: true, fromJson: ModelEndpoint._read_apiMode, toJson: ModelEndpoint._write_apiMode) ModelEndpointApiMode apiMode,@JsonKey(required: true, disallowNullValue: true) bool hasApiKey,@JsonKey(required: true, disallowNullValue: true) bool isDefault,@JsonKey(required: true, disallowNullValue: true) bool editable,@JsonKey(required: true, disallowNullValue: true) List<String> bots,@JsonKey(readValue: ModelEndpoint._extras, fromJson: ModelEndpoint._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ModelEndpointCopyWithImpl<$Res>
    implements $ModelEndpointCopyWith<$Res> {
  _$ModelEndpointCopyWithImpl(this._self, this._then);

  final ModelEndpoint _self;
  final $Res Function(ModelEndpoint) _then;

/// Create a copy of ModelEndpoint
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? baseUrl = null,Object? model = null,Object? models = null,Object? apiMode = null,Object? hasApiKey = null,Object? isDefault = null,Object? editable = null,Object? bots = null,Object? additionalProperties = null,}) {
  return _then(ModelEndpoint(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,baseUrl: null == baseUrl ? _self.baseUrl : baseUrl // ignore: cast_nullable_to_non_nullable
as String,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,models: null == models ? _self.models : models // ignore: cast_nullable_to_non_nullable
as List<String>,apiMode: null == apiMode ? _self.apiMode : apiMode // ignore: cast_nullable_to_non_nullable
as ModelEndpointApiMode,hasApiKey: null == hasApiKey ? _self.hasApiKey : hasApiKey // ignore: cast_nullable_to_non_nullable
as bool,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,editable: null == editable ? _self.editable : editable // ignore: cast_nullable_to_non_nullable
as bool,bots: null == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as List<String>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ModelEndpoint].
extension ModelEndpointPatterns on ModelEndpoint {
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
