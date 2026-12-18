// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'model_endpoint_save.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ModelEndpointSave {


/// Create a copy of ModelEndpointSave
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModelEndpointSaveCopyWith<ModelEndpointSave> get copyWith => _$ModelEndpointSaveCopyWithImpl<ModelEndpointSave>(this as ModelEndpointSave, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ModelEndpointSave;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModelEndpointSave&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.baseUrl, _this.baseUrl) || other.baseUrl == _this.baseUrl)&&(identical(other.model, _this.model) || other.model == _this.model)&&const DeepCollectionEquality().equals(other.models, _this.models)&&(identical(other.apiKey, _this.apiKey) || other.apiKey == _this.apiKey)&&(identical(other.apiMode, _this.apiMode) || other.apiMode == _this.apiMode)&&(identical(other.makeDefault, _this.makeDefault) || other.makeDefault == _this.makeDefault));
}


@override
int get hashCode {
  final _this = this as ModelEndpointSave;
  return Object.hash(runtimeType,_this.id,_this.name,_this.baseUrl,_this.model,const DeepCollectionEquality().hash(_this.models),_this.apiKey,_this.apiMode,_this.makeDefault);
}

@override
String toString() {
  final _this = this as ModelEndpointSave;
  return 'ModelEndpointSave(id: ${_this.id}, name: ${_this.name}, baseUrl: ${_this.baseUrl}, model: ${_this.model}, models: ${_this.models}, apiKey: ${_this.apiKey}, apiMode: ${_this.apiMode}, makeDefault: ${_this.makeDefault})';
}


}

/// @nodoc
abstract mixin class $ModelEndpointSaveCopyWith<$Res>  {
  factory $ModelEndpointSaveCopyWith(ModelEndpointSave value, $Res Function(ModelEndpointSave) _then) = _$ModelEndpointSaveCopyWithImpl;
@useResult
$Res call({
@JsonKey(disallowNullValue: true, includeIfNull: false) String? id,@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String baseUrl,@JsonKey(required: true, disallowNullValue: true) String model,@JsonKey(disallowNullValue: true, includeIfNull: false) List<String>? models,@JsonKey(includeIfNull: false) String? apiKey,@JsonKey(disallowNullValue: true, includeIfNull: false, fromJson: ModelEndpointSave._read_apiMode, toJson: ModelEndpointSave._write_apiMode) ModelEndpointApiMode? apiMode,@JsonKey(disallowNullValue: true, includeIfNull: false) bool? makeDefault
});




}
/// @nodoc
class _$ModelEndpointSaveCopyWithImpl<$Res>
    implements $ModelEndpointSaveCopyWith<$Res> {
  _$ModelEndpointSaveCopyWithImpl(this._self, this._then);

  final ModelEndpointSave _self;
  final $Res Function(ModelEndpointSave) _then;

/// Create a copy of ModelEndpointSave
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = null,Object? baseUrl = null,Object? model = null,Object? models = freezed,Object? apiKey = freezed,Object? apiMode = freezed,Object? makeDefault = freezed,}) {
  return _then(ModelEndpointSave(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,baseUrl: null == baseUrl ? _self.baseUrl : baseUrl // ignore: cast_nullable_to_non_nullable
as String,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,models: freezed == models ? _self.models : models // ignore: cast_nullable_to_non_nullable
as List<String>?,apiKey: freezed == apiKey ? _self.apiKey : apiKey // ignore: cast_nullable_to_non_nullable
as String?,apiMode: freezed == apiMode ? _self.apiMode : apiMode // ignore: cast_nullable_to_non_nullable
as ModelEndpointApiMode?,makeDefault: freezed == makeDefault ? _self.makeDefault : makeDefault // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [ModelEndpointSave].
extension ModelEndpointSavePatterns on ModelEndpointSave {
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
