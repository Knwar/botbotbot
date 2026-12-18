// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Models {


/// Create a copy of Models
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModelsCopyWith<Models> get copyWith => _$ModelsCopyWithImpl<Models>(this as Models, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Models;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Models&&(identical(other.default2, _this.default2) || other.default2 == _this.default2)&&(identical(other.scheduled, _this.scheduled) || other.scheduled == _this.scheduled)&&const DeepCollectionEquality().equals(other.providers, _this.providers)&&const DeepCollectionEquality().equals(other.botsOnOtherModel, _this.botsOnOtherModel)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as Models;
  return Object.hash(runtimeType,_this.default2,_this.scheduled,const DeepCollectionEquality().hash(_this.providers),const DeepCollectionEquality().hash(_this.botsOnOtherModel),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as Models;
  return 'Models(default2: ${_this.default2}, scheduled: ${_this.scheduled}, providers: ${_this.providers}, botsOnOtherModel: ${_this.botsOnOtherModel}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ModelsCopyWith<$Res>  {
  factory $ModelsCopyWith(Models value, $Res Function(Models) _then) = _$ModelsCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: "default", required: true, disallowNullValue: true) DefaultModel default2,@JsonKey(required: true, disallowNullValue: true) ScheduledModel scheduled,@JsonKey(required: true, disallowNullValue: true) List<ModelProvider> providers,@JsonKey(required: true, disallowNullValue: true) List<BotModel> botsOnOtherModel,@JsonKey(readValue: Models._extras, fromJson: Models._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});


$DefaultModelCopyWith<$Res> get default2;$ScheduledModelCopyWith<$Res> get scheduled;

}
/// @nodoc
class _$ModelsCopyWithImpl<$Res>
    implements $ModelsCopyWith<$Res> {
  _$ModelsCopyWithImpl(this._self, this._then);

  final Models _self;
  final $Res Function(Models) _then;

/// Create a copy of Models
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? default2 = null,Object? scheduled = null,Object? providers = null,Object? botsOnOtherModel = null,Object? additionalProperties = null,}) {
  return _then(Models(
default2: null == default2 ? _self.default2 : default2 // ignore: cast_nullable_to_non_nullable
as DefaultModel,scheduled: null == scheduled ? _self.scheduled : scheduled // ignore: cast_nullable_to_non_nullable
as ScheduledModel,providers: null == providers ? _self.providers : providers // ignore: cast_nullable_to_non_nullable
as List<ModelProvider>,botsOnOtherModel: null == botsOnOtherModel ? _self.botsOnOtherModel : botsOnOtherModel // ignore: cast_nullable_to_non_nullable
as List<BotModel>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}
/// Create a copy of Models
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DefaultModelCopyWith<$Res> get default2 {
  
  return $DefaultModelCopyWith<$Res>(_self.default2, (value) {
    return _then(_self.copyWith(default2: value));
  });
}/// Create a copy of Models
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ScheduledModelCopyWith<$Res> get scheduled {
  
  return $ScheduledModelCopyWith<$Res>(_self.scheduled, (value) {
    return _then(_self.copyWith(scheduled: value));
  });
}
}


/// Adds pattern-matching-related methods to [Models].
extension ModelsPatterns on Models {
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
