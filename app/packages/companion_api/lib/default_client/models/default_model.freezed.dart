// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'default_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DefaultModel {


/// Create a copy of DefaultModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DefaultModelCopyWith<DefaultModel> get copyWith => _$DefaultModelCopyWithImpl<DefaultModel>(this as DefaultModel, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DefaultModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DefaultModel&&(identical(other.provider, _this.provider) || other.provider == _this.provider)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.providerName, _this.providerName) || other.providerName == _this.providerName)&&const DeepCollectionEquality().equals(other.bots, _this.bots)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as DefaultModel;
  return Object.hash(runtimeType,_this.provider,_this.model,_this.providerName,const DeepCollectionEquality().hash(_this.bots),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as DefaultModel;
  return 'DefaultModel(provider: ${_this.provider}, model: ${_this.model}, providerName: ${_this.providerName}, bots: ${_this.bots}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $DefaultModelCopyWith<$Res>  {
  factory $DefaultModelCopyWith(DefaultModel value, $Res Function(DefaultModel) _then) = _$DefaultModelCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String provider,@JsonKey(required: true, disallowNullValue: true) String model,@JsonKey(required: true, disallowNullValue: true) String providerName,@JsonKey(required: true, disallowNullValue: true) List<String> bots,@JsonKey(readValue: DefaultModel._extras, fromJson: DefaultModel._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$DefaultModelCopyWithImpl<$Res>
    implements $DefaultModelCopyWith<$Res> {
  _$DefaultModelCopyWithImpl(this._self, this._then);

  final DefaultModel _self;
  final $Res Function(DefaultModel) _then;

/// Create a copy of DefaultModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? provider = null,Object? model = null,Object? providerName = null,Object? bots = null,Object? additionalProperties = null,}) {
  return _then(DefaultModel(
provider: null == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String,model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,providerName: null == providerName ? _self.providerName : providerName // ignore: cast_nullable_to_non_nullable
as String,bots: null == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as List<String>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [DefaultModel].
extension DefaultModelPatterns on DefaultModel {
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
