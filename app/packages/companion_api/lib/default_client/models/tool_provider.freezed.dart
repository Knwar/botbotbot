// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tool_provider.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ToolProvider {


/// Create a copy of ToolProvider
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ToolProviderCopyWith<ToolProvider> get copyWith => _$ToolProviderCopyWithImpl<ToolProvider>(this as ToolProvider, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ToolProvider;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ToolProvider&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.badge, _this.badge) || other.badge == _this.badge)&&(identical(other.tag, _this.tag) || other.tag == _this.tag)&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.needsSubscription, _this.needsSubscription) || other.needsSubscription == _this.needsSubscription)&&const DeepCollectionEquality().equals(other.keys, _this.keys)&&(identical(other.postSetup, _this.postSetup) || other.postSetup == _this.postSetup)&&const DeepCollectionEquality().equals(other.webCapabilities, _this.webCapabilities)&&const DeepCollectionEquality().equals(other.additionalProperties, _this.additionalProperties));
}


@override
int get hashCode {
  final _this = this as ToolProvider;
  return Object.hash(runtimeType,_this.name,_this.badge,_this.tag,_this.active,_this.status,_this.needsSubscription,const DeepCollectionEquality().hash(_this.keys),_this.postSetup,const DeepCollectionEquality().hash(_this.webCapabilities),const DeepCollectionEquality().hash(_this.additionalProperties));
}

@override
String toString() {
  final _this = this as ToolProvider;
  return 'ToolProvider(name: ${_this.name}, badge: ${_this.badge}, tag: ${_this.tag}, active: ${_this.active}, status: ${_this.status}, needsSubscription: ${_this.needsSubscription}, keys: ${_this.keys}, postSetup: ${_this.postSetup}, webCapabilities: ${_this.webCapabilities}, additionalProperties: ${_this.additionalProperties})';
}


}

/// @nodoc
abstract mixin class $ToolProviderCopyWith<$Res>  {
  factory $ToolProviderCopyWith(ToolProvider value, $Res Function(ToolProvider) _then) = _$ToolProviderCopyWithImpl;
@useResult
$Res call({
@JsonKey(required: true, disallowNullValue: true) String name,@JsonKey(required: true, disallowNullValue: true) String badge,@JsonKey(required: true, disallowNullValue: true) String tag,@JsonKey(required: true, disallowNullValue: true) bool active,@JsonKey(required: true, disallowNullValue: true, fromJson: ToolProvider._read_status, toJson: ToolProvider._write_status) ToolProviderStatus status,@JsonKey(required: true, disallowNullValue: true) bool needsSubscription,@JsonKey(required: true, disallowNullValue: true) List<ToolProviderKey> keys,@JsonKey(required: true) String? postSetup,@JsonKey(required: true, disallowNullValue: true) List<String> webCapabilities,@JsonKey(readValue: ToolProvider._extras, fromJson: ToolProvider._readExtras, includeToJson: false) Map<String, Object?> additionalProperties
});




}
/// @nodoc
class _$ToolProviderCopyWithImpl<$Res>
    implements $ToolProviderCopyWith<$Res> {
  _$ToolProviderCopyWithImpl(this._self, this._then);

  final ToolProvider _self;
  final $Res Function(ToolProvider) _then;

/// Create a copy of ToolProvider
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? badge = null,Object? tag = null,Object? active = null,Object? status = null,Object? needsSubscription = null,Object? keys = null,Object? postSetup = freezed,Object? webCapabilities = null,Object? additionalProperties = null,}) {
  return _then(ToolProvider(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,badge: null == badge ? _self.badge : badge // ignore: cast_nullable_to_non_nullable
as String,tag: null == tag ? _self.tag : tag // ignore: cast_nullable_to_non_nullable
as String,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ToolProviderStatus,needsSubscription: null == needsSubscription ? _self.needsSubscription : needsSubscription // ignore: cast_nullable_to_non_nullable
as bool,keys: null == keys ? _self.keys : keys // ignore: cast_nullable_to_non_nullable
as List<ToolProviderKey>,postSetup: freezed == postSetup ? _self.postSetup : postSetup // ignore: cast_nullable_to_non_nullable
as String?,webCapabilities: null == webCapabilities ? _self.webCapabilities : webCapabilities // ignore: cast_nullable_to_non_nullable
as List<String>,additionalProperties: null == additionalProperties ? _self.additionalProperties : additionalProperties // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [ToolProvider].
extension ToolProviderPatterns on ToolProvider {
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
